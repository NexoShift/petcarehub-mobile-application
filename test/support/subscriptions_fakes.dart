import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/infrastructure/link_launcher.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/ai_credits.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/checkout_session.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/plan.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscriber_type.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscription.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscription_status.dart';
import 'package:petcare_mobile_application/subscriptions/domain/repositories/subscriptions_repository.dart';

const ownerBasic = Plan(
  id: 1,
  code: 'PET_OWNER_BASIC',
  name: 'Dueño Básico',
  subscriberType: SubscriberType.petOwner,
  isPremium: false,
  monthlyPrice: 9.9,
  currency: 'PEN',
  maxPets: 1,
  monthlyLlmCredits: 10,
);

const ownerPremium = Plan(
  id: 2,
  code: 'PET_OWNER_PREMIUM',
  name: 'Dueño Premium',
  subscriberType: SubscriberType.petOwner,
  isPremium: true,
  monthlyPrice: 29.9,
  currency: 'PEN',
  maxPets: 5,
  monthlyComputerVisionCredits: 20,
  monthlyLlmCredits: 50,
);

const clinicBasic = Plan(
  id: 3,
  code: 'CLINIC_BASIC',
  name: 'Clínica Básico',
  subscriberType: SubscriberType.clinic,
  isPremium: false,
  monthlyPrice: 99,
  currency: 'PEN',
  maxVeterinarians: 3,
  monthlyComputerVisionCredits: 50,
  monthlyLlmCredits: 100,
);

Subscription subscriptionOf(
  Plan plan, {
  SubscriptionStatus status = SubscriptionStatus.active,
  int accountId = 10,
  bool cancelAtPeriodEnd = false,
}) {
  final now = DateTime.now().toUtc();
  final paid = status != SubscriptionStatus.pending;
  return Subscription(
    id: 30,
    accountId: accountId,
    planId: plan.id,
    planCode: plan.code,
    status: status,
    currentPeriodStart: paid ? now.subtract(const Duration(days: 3)) : null,
    currentPeriodEnd: paid ? now.add(const Duration(days: 27)) : null,
    cancelAtPeriodEnd: cancelAtPeriodEnd,
  );
}

/// Subscriptions en memoria. Por defecto la cuenta ya pagó su plan, para que
/// las pruebas de otros BC no se topen con el aviso de plan.
class FakeSubscriptionsRepository implements SubscriptionsRepository {
  FakeSubscriptionsRepository({this.current, bool active = true}) {
    if (active && current == null) current = subscriptionOf(ownerPremium);
  }

  Subscription? current;
  final calls = <String>[];
  ApiError? checkoutError;

  /// Créditos disponibles de cada tipo; el fake los descuenta al usarlos.
  int llmAvailable = 50;
  int visionAvailable = 20;

  @override
  Future<AiCredits> getAiCredits(int accountId) async {
    if (!(current?.isActive ?? false)) {
      throw const ApiError(status: 403, message: 'An active subscription is required');
    }
    return AiCredits(
      llm: CreditBalance(limit: 50, reserved: 0, consumed: 50 - llmAvailable, available: llmAvailable),
      computerVision: CreditBalance(
        limit: 20,
        reserved: 0,
        consumed: 20 - visionAvailable,
        available: visionAvailable,
      ),
    );
  }

  @override
  Future<List<Plan>> getPlans(SubscriberType subscriberType) async =>
      [ownerBasic, ownerPremium, clinicBasic].where((p) => p.subscriberType == subscriberType).toList();

  @override
  Future<Subscription?> getSubscription(int accountId) async {
    calls.add('get');
    return current;
  }

  @override
  Future<Subscription> subscribe({required int accountId, required int planId}) async {
    calls.add('subscribe:$planId');
    final plan = [ownerBasic, ownerPremium, clinicBasic].firstWhere((p) => p.id == planId);
    return current = subscriptionOf(plan, status: SubscriptionStatus.pending, accountId: accountId);
  }

  @override
  Future<CheckoutSession> createCheckoutSession(int accountId) async {
    calls.add('checkout');
    if (checkoutError != null) throw checkoutError!;
    return CheckoutSession(
      subscriptionId: current!.id,
      sessionId: 'cs_test_1',
      checkoutUrl: Uri.parse('https://checkout.stripe.com/c/pay/cs_test_1'),
    );
  }

  @override
  Future<void> setCancelAtPeriodEnd({required int accountId, required bool cancel}) async {
    calls.add('cancel:$cancel');
    final plan = [ownerBasic, ownerPremium, clinicBasic].firstWhere((p) => p.id == current!.planId);
    current = subscriptionOf(plan, accountId: accountId, cancelAtPeriodEnd: cancel);
  }
}

class FakeLinkLauncher implements LinkLauncher {
  final opened = <Uri>[];
  bool canOpen = true;

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return canOpen;
  }
}
