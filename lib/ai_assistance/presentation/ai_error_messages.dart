import '../../shared/domain/api_error.dart';
import '../../subscriptions/presentation/subscription_error_messages.dart';

/// Mensajes en español para los errores de AI Assistance.
String aiErrorMessage(ApiError error) {
  final plan = planRestrictionMessage(error);
  if (plan != null) return plan;
  if (error.isNetworkError) return error.message;
  return switch (error.status) {
    503 => 'El asistente no está disponible en este momento. Intenta en unos minutos.',
    422 => 'La imagen no se puede evaluar. Toma otra foto con buena luz y enfocada.',
    413 => 'La imagen pesa demasiado (máximo 10 MB).',
    403 => 'No tienes acceso a esta mascota.',
    400 => 'Revisa lo que escribiste.',
    _ => 'No se pudo completar el pedido. Inténtalo otra vez.',
  };
}
