import '../../domain/model/ai_credits.dart';
import '../../domain/model/checkout_session.dart';
import '../../domain/model/plan.dart';
import '../../domain/model/subscriber_type.dart';
import '../../domain/model/subscription.dart';
import '../../domain/model/subscription_status.dart';

/// JSON de Subscriptions → modelos de dominio.
class SubscriptionAssemblers {
  const SubscriptionAssemblers._();

  static int _id(dynamic value) => (value as num).toInt();

  static int? _int(dynamic value) => (value as num?)?.toInt();

  static DateTime? _instant(dynamic value) =>
      value == null ? null : DateTime.parse(value as String);

  static Plan plan(Map<String, dynamic> json) => Plan(
        id: _id(json['id']),
        code: json['code'] as String,
        name: json['name'] as String? ?? json['code'] as String,
        subscriberType: SubscriberType.fromApi(json['subscriberType'] as String),
        isPremium: json['planType'] == 'PREMIUM',
        monthlyPrice: (json['monthlyPrice'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'PEN',
        maxPets: _int(json['maxPets']),
        maxVeterinarians: _int(json['maxVeterinarians']),
        monthlyComputerVisionCredits: _int(json['monthlyComputerVisionCredits']) ?? 0,
        monthlyLlmCredits: _int(json['monthlyLlmCredits']) ?? 0,
      );

  static List<Plan> plans(dynamic json) => [
        for (final item in (json as List? ?? const [])) plan(item as Map<String, dynamic>),
      ]..sort((a, b) => a.monthlyPrice.compareTo(b.monthlyPrice));

  static Subscription subscription(Map<String, dynamic> json) => Subscription(
        id: _id(json['id']),
        accountId: _id(json['accountId']),
        planId: _id(json['planId']),
        planCode: json['planCode'] as String? ?? '',
        status: SubscriptionStatus.fromApi(json['status'] as String),
        currentPeriodStart: _instant(json['currentPeriodStart']),
        currentPeriodEnd: _instant(json['currentPeriodEnd']),
        cancelAtPeriodEnd: json['cancelAtPeriodEnd'] as bool? ?? false,
      );

  static AiCredits aiCredits(Map<String, dynamic> json) => AiCredits(
        computerVision: _balance(json['computerVision']),
        llm: _balance(json['llm']),
        periodEnd: _instant(json['periodEnd']),
      );

  static CreditBalance _balance(dynamic json) {
    final map = json as Map<String, dynamic>? ?? const {};
    return CreditBalance(
      limit: _int(map['limit']) ?? 0,
      reserved: _int(map['reserved']) ?? 0,
      consumed: _int(map['consumed']) ?? 0,
      available: _int(map['available']) ?? 0,
    );
  }

  static CheckoutSession checkoutSession(Map<String, dynamic> json) => CheckoutSession(
        subscriptionId: _id(json['subscriptionId']),
        sessionId: json['sessionId'] as String,
        checkoutUrl: Uri.parse(json['checkoutUrl'] as String),
        expiresAt: _instant(json['expiresAt']),
      );
}
