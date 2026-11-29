import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/infrastructure/api_client.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscriber_type.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscription_status.dart';
import 'package:petcare_mobile_application/subscriptions/infrastructure/subscriptions_api.dart';

void main() {
  SubscriptionsApi apiWith(MockClientHandler handler) => SubscriptionsApi(ApiClient(
        baseUrl: 'http://api.test/api/v1',
        tokenProvider: InMemorySessionStorage(),
        httpClient: MockClient(handler),
      ));

  const subscriptionJson = {
    'id': 3,
    'accountId': 10,
    'planId': 2,
    'planCode': 'PET_OWNER_PREMIUM',
    'status': 'ACTIVE',
    'currentPeriodStart': '2026-11-01T00:00:00Z',
    'currentPeriodEnd': '2026-12-01T00:00:00Z',
    'cancelAtPeriodEnd': false,
  };

  test('lista los planes del tipo de cuenta ordenados por precio', () async {
    final api = apiWith((request) async {
      expect(request.url.path, '/api/v1/plans');
      expect(request.url.queryParameters['subscriberType'], 'PET_OWNER');
      // El backend responde UTF-8 ("Básico"): se envían bytes, como en producción.
      return http.Response.bytes(
        utf8.encode(jsonEncode([
          {
            'id': 2, 'code': 'PET_OWNER_PREMIUM', 'name': 'Premium', 'subscriberType': 'PET_OWNER',
            'planType': 'PREMIUM', 'monthlyPrice': 29.9, 'currency': 'PEN', 'maxPets': 5,
            'monthlyComputerVisionCredits': 20, 'monthlyLlmCredits': 50,
          },
          {
            'id': 1, 'code': 'PET_OWNER_BASIC', 'name': 'Básico', 'subscriberType': 'PET_OWNER',
            'planType': 'BASIC', 'monthlyPrice': 9.9, 'currency': 'PEN', 'maxPets': 1,
            'monthlyComputerVisionCredits': 0, 'monthlyLlmCredits': 10,
          },
        ])),
        200,
      );
    });

    final plans = await api.getPlans(SubscriberType.petOwner);

    expect(plans.map((p) => p.code), ['PET_OWNER_BASIC', 'PET_OWNER_PREMIUM']);
    expect(plans.first.priceLabel, 'S/ 9.90');
    expect(plans.first.features, ['1 mascota', '10 consultas al asistente IA al mes']);
    expect(plans.last.isPremium, isTrue);
    expect(plans.last.features, contains('20 análisis de imágenes al mes'));
  });

  test('sin suscripción (404) devuelve null', () async {
    final api = apiWith((_) async => http.Response(jsonEncode({'status': 404, 'message': 'x'}), 404));
    expect(await api.getSubscription(10), isNull);
  });

  test('lee la suscripción y su periodo', () async {
    final api = apiWith((request) async {
      expect(request.url.path, '/api/v1/accounts/10/subscription');
      return http.Response(jsonEncode(subscriptionJson), 200);
    });

    final subscription = (await api.getSubscription(10))!;

    expect(subscription.status, SubscriptionStatus.active);
    expect(subscription.isActiveAt(DateTime.utc(2026, 11, 15)), isTrue);
    expect(subscription.isActiveAt(DateTime.utc(2026, 12, 2)), isFalse);
  });

  test('suscribirse envía el planId', () async {
    final api = apiWith((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/accounts/10/subscriptions');
      expect(jsonDecode(request.body), {'planId': 2});
      return http.Response(jsonEncode({...subscriptionJson, 'status': 'PENDING'}), 201);
    });

    final subscription = await api.subscribe(accountId: 10, planId: 2);
    expect(subscription.isPending, isTrue);
  });

  test('crea la sesión de Stripe Checkout', () async {
    final api = apiWith((request) async {
      expect(request.url.path, '/api/v1/accounts/10/subscription/checkout-sessions');
      return http.Response(
        jsonEncode({
          'subscriptionId': 3,
          'sessionId': 'cs_test_1',
          'checkoutUrl': 'https://checkout.stripe.com/c/pay/cs_test_1',
          'expiresAt': '2026-11-27T20:00:00Z',
        }),
        201,
      );
    });

    final session = await api.createCheckoutSession(10);
    expect(session.checkoutUrl.host, 'checkout.stripe.com');
  });

  test('programar la cancelación usa PATCH', () async {
    final api = apiWith((request) async {
      expect(request.method, 'PATCH');
      expect(jsonDecode(request.body), {'cancelAtPeriodEnd': true});
      return http.Response('', 204);
    });

    await api.setCancelAtPeriodEnd(accountId: 10, cancel: true);
  });

  test('lee los créditos de IA del periodo', () async {
    final api = apiWith((request) async {
      expect(request.url.path, '/api/v1/accounts/10/subscription/ai-credits');
      return http.Response(
        jsonEncode({
          'subscriptionId': 3,
          'accountId': 10,
          'periodStart': '2026-11-01T00:00:00Z',
          'periodEnd': '2026-12-01T00:00:00Z',
          'computerVision': {'limit': 20, 'reserved': 1, 'consumed': 4, 'available': 15},
          'llm': {'limit': 50, 'reserved': 0, 'consumed': 50, 'available': 0},
        }),
        200,
      );
    });
    final credits = await api.getAiCredits(10);
    expect(credits.computerVision.available, 15);
    expect(credits.llm.isExhausted, isTrue);
  });

  test('otros errores llegan como ApiError', () async {
    final api = apiWith((_) async =>
        http.Response(jsonEncode({'status': 503, 'message': 'Checkout is temporarily unavailable'}), 503));
    expect(api.createCheckoutSession(10), throwsA(isA<ApiError>().having((e) => e.status, 'status', 503)));
  });
}
