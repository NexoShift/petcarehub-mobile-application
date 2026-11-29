import 'subscription_status.dart';

/// Suscripción de la cuenta (GET /accounts/{id}/subscription).
class Subscription {
  const Subscription({
    required this.id,
    required this.accountId,
    required this.planId,
    required this.planCode,
    required this.status,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.cancelAtPeriodEnd = false,
  });

  final int id;
  final int accountId;
  final int planId;
  final String planCode;
  final SubscriptionStatus status;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;

  /// El dueño pidió no renovar: sigue activa hasta [currentPeriodEnd].
  final bool cancelAtPeriodEnd;

  /// Misma regla que Subscription.isActive() del backend: estado ACTIVE y
  /// dentro del periodo pagado. Solo así se pueden registrar mascotas o usar la IA.
  bool isActiveAt(DateTime now) =>
      status == SubscriptionStatus.active &&
      currentPeriodStart != null &&
      currentPeriodEnd != null &&
      !currentPeriodStart!.isAfter(now) &&
      currentPeriodEnd!.isAfter(now);

  bool get isActive => isActiveAt(DateTime.now());

  /// Nunca se pagó: el backend deja cambiar de plan con otro POST.
  bool get isPending => status == SubscriptionStatus.pending;

  /// Terminó (cancelada o vencida): se puede suscribir de nuevo.
  bool get hasEnded =>
      status == SubscriptionStatus.canceled || status == SubscriptionStatus.expired;
}
