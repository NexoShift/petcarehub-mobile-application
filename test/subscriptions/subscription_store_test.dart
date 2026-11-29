import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/subscriptions/application/subscription_store.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscriber_type.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscription_status.dart';

import '../support/subscriptions_fakes.dart';

void main() {
  late FakeSubscriptionsRepository repository;
  late FakeLinkLauncher launcher;
  late SubscriptionStore store;

  setUp(() {
    repository = FakeSubscriptionsRepository(active: false);
    launcher = FakeLinkLauncher();
    store = SubscriptionStore(repository: repository, launcher: launcher);
  });

  Future<void> load() =>
      store.load(accountId: 10, subscriberType: SubscriberType.petOwner);

  test('sin suscripción carga los planes del dueño y permite elegir', () async {
    await load();
    expect(store.plans.map((p) => p.code), ['PET_OWNER_BASIC', 'PET_OWNER_PREMIUM']);
    expect(store.subscription, isNull);
    expect(store.hasActivePlan, isFalse);
    expect(store.canChoosePlan, isTrue);
  });

  test('elegir plan crea la suscripción y abre Stripe Checkout', () async {
    await load();
    await store.choosePlan(accountId: 10, plan: ownerPremium);

    expect(repository.calls, ['get', 'subscribe:2', 'checkout']);
    expect(launcher.opened.single.host, 'checkout.stripe.com');
    expect(store.subscription!.status, SubscriptionStatus.pending);
    expect(store.hasActivePlan, isFalse, reason: 'solo el webhook de Stripe la activa');
  });

  test('un PENDING del mismo plan reutiliza el checkout; de otro plan lo cambia', () async {
    repository.current = subscriptionOf(ownerBasic, status: SubscriptionStatus.pending);
    await load();

    await store.choosePlan(accountId: 10, plan: ownerBasic);
    expect(repository.calls, ['get', 'checkout']);

    await store.choosePlan(accountId: 10, plan: ownerPremium);
    expect(repository.calls.skip(2), ['subscribe:2', 'checkout']);
  });

  test('una suscripción cancelada se reinicia con otro POST', () async {
    repository.current = subscriptionOf(ownerBasic, status: SubscriptionStatus.canceled);
    await load();
    await store.choosePlan(accountId: 10, plan: ownerBasic);
    expect(repository.calls, contains('subscribe:1'));
  });

  test('con el plan activo no deja elegir otro', () async {
    repository.current = subscriptionOf(ownerBasic);
    await load();
    expect(store.hasActivePlan, isTrue);
    expect(store.currentPlan, ownerBasic);
    expect(store.canChoosePlan, isFalse);
    expect(store.choosePlan(accountId: 10, plan: ownerPremium), throwsA(isA<ApiError>()));
  });

  test('si no se puede abrir el navegador avisa y suelta el spinner', () async {
    launcher.canOpen = false;
    await load();
    await expectLater(store.choosePlan(accountId: 10, plan: ownerBasic), throwsA(isA<ApiError>()));
    expect(store.checkoutPlanId, isNull);
  });

  test('un error de Stripe (503) llega a la vista', () async {
    repository.checkoutError = const ApiError(status: 503, message: 'Checkout is temporarily unavailable');
    await load();
    await expectLater(
      store.choosePlan(accountId: 10, plan: ownerBasic),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 503)),
    );
  });

  test('al volver de Stripe refresh lee el estado que dejó el webhook', () async {
    await load();
    await store.choosePlan(accountId: 10, plan: ownerBasic);
    repository.current = subscriptionOf(ownerBasic);

    await store.refresh(10);
    expect(store.hasActivePlan, isTrue);
  });

  test('programa y revierte la cancelación', () async {
    repository.current = subscriptionOf(ownerBasic);
    await load();

    await store.setCancelAtPeriodEnd(accountId: 10, cancel: true);
    expect(store.subscription!.cancelAtPeriodEnd, isTrue);
    expect(store.hasActivePlan, isTrue, reason: 'sigue activa hasta fin de periodo');

    await store.setCancelAtPeriodEnd(accountId: 10, cancel: false);
    expect(store.subscription!.cancelAtPeriodEnd, isFalse);
  });

  test('clear borra todo al cerrar sesión', () async {
    await load();
    store.clear();
    expect(store.status, SubscriptionLoadStatus.idle);
    expect(store.plans, isEmpty);
  });
}
