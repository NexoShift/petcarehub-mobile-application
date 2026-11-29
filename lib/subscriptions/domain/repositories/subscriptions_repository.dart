import '../model/ai_credits.dart';
import '../model/checkout_session.dart';
import '../model/plan.dart';
import '../model/subscriber_type.dart';
import '../model/subscription.dart';

/// Puerto de Subscriptions. El pago real lo hace Stripe Checkout; la app solo
/// crea la sesión y luego consulta el estado que el webhook dejó en el backend.
abstract interface class SubscriptionsRepository {
  /// GET /plans?subscriberType= (público).
  Future<List<Plan>> getPlans(SubscriberType subscriberType);

  /// GET /accounts/{id}/subscription. null si la cuenta aún no eligió plan (404).
  Future<Subscription?> getSubscription(int accountId);

  /// POST /accounts/{id}/subscriptions. Crea la suscripción PENDING, cambia el
  /// plan de una que nunca se pagó o reinicia una cancelada o vencida.
  Future<Subscription> subscribe({required int accountId, required int planId});

  /// POST /accounts/{id}/subscription/checkout-sessions.
  Future<CheckoutSession> createCheckoutSession(int accountId);

  /// PATCH /accounts/{id}/subscription: programa (true) o revierte (false) la cancelación.
  Future<void> setCancelAtPeriodEnd({required int accountId, required bool cancel});

  /// GET /accounts/{id}/subscription/ai-credits (403 sin plan activo).
  Future<AiCredits> getAiCredits(int accountId);
}
