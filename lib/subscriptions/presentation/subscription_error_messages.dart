import '../../shared/domain/api_error.dart';

/// Mensajes en español para los errores del flujo de pago.
String subscriptionErrorMessage(ApiError error) {
  if (error.isNetworkError) return error.message;
  return switch (error.status) {
    503 => 'El pago con Stripe no está disponible en este momento. Intenta en unos minutos.',
    409 => 'Tu suscripción cambió mientras tanto. Desliza hacia abajo para actualizar.',
    400 => 'Ese plan no corresponde a tu tipo de cuenta.',
    403 => 'Solo el titular de la cuenta puede gestionar el plan.',
    _ => error.message,
  };
}

/// Traduce los errores de límites del plan que devuelven otros contextos
/// (registrar mascotas, pacientes, usar la IA). null si el error no es del plan.
String? planRestrictionMessage(ApiError error) {
  final message = error.message.toLowerCase();
  if (error.isForbidden && message.contains('active subscription')) {
    return 'Necesitas un plan activo para hacer esto. Actívalo en Perfil > Mi plan.';
  }
  if (error.isForbidden && message.contains('plan does not include')) {
    return 'Tu plan actual no incluye esta función.';
  }
  if (error.isConflict && message.contains('maximum number')) {
    return 'Llegaste al límite de tu plan. Mejora tu plan para registrar más.';
  }
  if (error.isConflict && message.contains('no available credits')) {
    return 'Ya usaste los créditos de IA de este mes. Se renuevan con tu plan.';
  }
  return null;
}
