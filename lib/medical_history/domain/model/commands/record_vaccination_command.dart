import '../medical_history_field_limits.dart';
import 'medical_history_validation.dart';

/// Registra una vacuna aplicada. Solo el veterinario.
class RecordVaccinationCommand {
  RecordVaccinationCommand({
    required int petId,
    required String vaccineName,
    required DateTime appliedOn,
    required DateTime today,
    this.doseNumber,
    DateTime? nextDoseOn,
    String? batchNumber,
    String? notes,
  }) : petId = MedicalHistoryValidation.requireId(petId),
       vaccineName = MedicalHistoryValidation.requireText(
         vaccineName,
         MedicalHistoryFieldLimits.vaccineName,
       ),
       appliedOn = MedicalHistoryValidation.day(appliedOn),
       nextDoseOn = nextDoseOn == null ? null : MedicalHistoryValidation.day(nextDoseOn),
       batchNumber = MedicalHistoryValidation.optionalText(
         batchNumber,
         MedicalHistoryFieldLimits.batchNumber,
       ),
       notes = MedicalHistoryValidation.optionalText(notes, MedicalHistoryFieldLimits.notes) {
    // Mismas reglas que VaccinationRecord del backend.
    if (this.appliedOn.isAfter(MedicalHistoryValidation.day(today))) {
      throw const MedicalHistoryValidationException('La fecha de aplicación no puede ser futura.');
    }
    if (this.nextDoseOn != null && !this.nextDoseOn!.isAfter(this.appliedOn)) {
      throw const MedicalHistoryValidationException(
        'El refuerzo debe ser después de la fecha de aplicación.',
      );
    }
    final dose = doseNumber;
    if (dose != null && (dose < 1 || dose > MedicalHistoryFieldLimits.maxDoseNumber)) {
      throw const MedicalHistoryValidationException(
        'La dosis debe estar entre 1 y ${MedicalHistoryFieldLimits.maxDoseNumber}.',
      );
    }
  }

  final int petId;
  final String vaccineName;
  final int? doseNumber;
  final DateTime appliedOn;
  final DateTime? nextDoseOn;
  final String? batchNumber;
  final String? notes;
}
