import '../allergy.dart';
import '../medical_history_field_limits.dart';
import 'medical_history_validation.dart';

/// Registra una alergia. Lo pueden hacer el dueño y el veterinario.
class RecordAllergyCommand {
  RecordAllergyCommand({
    required int petId,
    required String allergen,
    required this.severity,
    String? reaction,
    String? notes,
  }) : petId = MedicalHistoryValidation.requireId(petId),
       allergen = MedicalHistoryValidation.requireText(allergen, MedicalHistoryFieldLimits.allergen),
       reaction = MedicalHistoryValidation.optionalText(reaction, MedicalHistoryFieldLimits.reaction),
       notes = MedicalHistoryValidation.optionalText(notes, MedicalHistoryFieldLimits.notes);

  final int petId;
  final String allergen;
  final AllergySeverity severity;
  final String? reaction;
  final String? notes;
}
