import '../model/commands/record_allergy_command.dart';
import '../model/commands/record_vaccination_command.dart';
import '../model/medical_history.dart';

/// Puerto de Medical History. Cada escritura devuelve la historia completa.
abstract interface class MedicalHistoryRepository {
  /// GET /pets/{petId}/medical-history (dueño o veterinario tratante; 403 si no).
  Future<MedicalHistory> getHistory(int petId);

  Future<MedicalHistory> recordAllergy(RecordAllergyCommand command);

  /// Solo ROLE_VETERINARIAN.
  Future<MedicalHistory> recordVaccination(RecordVaccinationCommand command);
}
