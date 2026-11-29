import '../../shared/domain/api_error.dart';
import '../../shared/infrastructure/api_client.dart';
import '../domain/model/ai_credits.dart';
import '../domain/model/checkout_session.dart';
import '../domain/model/plan.dart';
import '../domain/model/subscriber_type.dart';
import '../domain/model/subscription.dart';
import '../domain/repositories/subscriptions_repository.dart';
import 'assemblers/subscription_assemblers.dart';

/// Adaptador HTTP de Subscriptions.
class SubscriptionsApi implements SubscriptionsRepository {
  SubscriptionsApi(this._client);

  final ApiClient _client;

  String _account(int accountId) => '/accounts/$accountId';

  @override
  Future<List<Plan>> getPlans(SubscriberType subscriberType) async => SubscriptionAssemblers.plans(
        await _client.get('/plans', query: {'subscriberType': subscriberType.apiValue}),
      );

  @override
  Future<Subscription?> getSubscription(int accountId) async {
    try {
      final json = await _client.get('${_account(accountId)}/subscription');
      return SubscriptionAssemblers.subscription(json as Map<String, dynamic>);
    } on ApiError catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  @override
  Future<Subscription> subscribe({required int accountId, required int planId}) async {
    final json = await _client.post('${_account(accountId)}/subscriptions', body: {'planId': planId});
    return SubscriptionAssemblers.subscription(json as Map<String, dynamic>);
  }

  @override
  Future<CheckoutSession> createCheckoutSession(int accountId) async {
    final json = await _client.post('${_account(accountId)}/subscription/checkout-sessions');
    return SubscriptionAssemblers.checkoutSession(json as Map<String, dynamic>);
  }

  @override
  Future<AiCredits> getAiCredits(int accountId) async => SubscriptionAssemblers.aiCredits(
        await _client.get('${_account(accountId)}/subscription/ai-credits') as Map<String, dynamic>,
      );

  @override
  Future<void> setCancelAtPeriodEnd({required int accountId, required bool cancel}) =>
      _client.patch('${_account(accountId)}/subscription', body: {'cancelAtPeriodEnd': cancel});
}
