/// Sesión de pago de Stripe Checkout. La app abre [checkoutUrl] en el navegador.
class CheckoutSession {
  const CheckoutSession({
    required this.subscriptionId,
    required this.sessionId,
    required this.checkoutUrl,
    this.expiresAt,
  });

  final int subscriptionId;
  final String sessionId;
  final Uri checkoutUrl;
  final DateTime? expiresAt;
}
