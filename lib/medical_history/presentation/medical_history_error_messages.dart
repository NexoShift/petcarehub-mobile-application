import '../../shared/domain/api_error.dart';

/// Mensajes en español para los errores de Medical History.
String medicalHistoryErrorMessage(ApiError error) {
  if (error.isNetworkError) return error.message;
  return switch (error.status) {
    403 => 'No tienes acceso a la historia de esta mascota.',
    404 => 'La mascota no existe.',
    400 => 'Revisa los datos ingresados.',
    _ => 'No se pudo completar la operación. Inténtalo otra vez.',
  };
}
