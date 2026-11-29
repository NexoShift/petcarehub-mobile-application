import '../clinical_attention_exception.dart';
import '../value_objects/clinical_field_limits.dart';
import 'command_validation.dart';

/// Registra un tratamiento en una consulta en curso.
class RegisterTreatmentCommand {
  RegisterTreatmentCommand({
    required int consultationId,
    required String description,
    required String instruction,
    required DateTime startDate,
    DateTime? endDate,
  }) : consultationId = CommandValidation.requireId(consultationId),
       description = CommandValidation.requireText(
         description,
         ClinicalFieldLimits.treatmentDescription,
       ),
       instruction = CommandValidation.requireText(
         instruction,
         ClinicalFieldLimits.treatmentInstruction,
       ),
       startDate = _day(startDate),
       endDate = endDate == null ? null : _day(endDate) {
    // Misma regla que el backend: el fin no puede ser antes del inicio.
    if (this.endDate != null && this.endDate!.isBefore(this.startDate)) {
      throw const ClinicalAttentionException(ClinicalAttentionErrorCode.invalidTreatmentDates);
    }
  }

  final int consultationId;
  final String description;
  final String instruction;

  /// Solo la fecha (LocalDate en el backend).
  final DateTime startDate;
  final DateTime? endDate;

  static DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);
}
