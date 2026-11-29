/// Estados de la suscripción. Coinciden con SubscriptionStatus del backend.
enum SubscriptionStatus {
  /// Creada, esperando el pago en Stripe.
  pending('PENDING', 'Pago pendiente'),
  active('ACTIVE', 'Activo'),

  /// Stripe no pudo cobrar la renovación y está reintentando.
  pastDue('PAST_DUE', 'Pago atrasado'),
  canceled('CANCELED', 'Cancelado'),
  expired('EXPIRED', 'Vencido');

  const SubscriptionStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SubscriptionStatus fromApi(String value) =>
      SubscriptionStatus.values.firstWhere((status) => status.apiValue == value);
}
