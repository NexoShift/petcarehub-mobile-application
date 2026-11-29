/// Un dato no cumple las reglas antes de llamar a la API. [message] ya está en español.
class MedicalHistoryValidationException implements Exception {
  const MedicalHistoryValidationException(this.message);

  final String message;

  @override
  String toString() => 'MedicalHistoryValidationException: $message';
}

/// Validaciones compartidas por los commands de Medical History.
abstract final class MedicalHistoryValidation {
  static int requireId(int value) =>
      value > 0 ? value : throw const MedicalHistoryValidationException('Mascota no válida.');

  static String requireText(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) throw const MedicalHistoryValidationException('Completa los campos obligatorios.');
    if (trimmed.length > maxLength) {
      throw MedicalHistoryValidationException('Máximo $maxLength caracteres.');
    }
    return trimmed;
  }

  static String? optionalText(String? value, int maxLength) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length > maxLength) {
      throw MedicalHistoryValidationException('Máximo $maxLength caracteres.');
    }
    return trimmed.isEmpty ? null : trimmed;
  }

  static DateTime day(DateTime value) => DateTime(value.year, value.month, value.day);
}
