import '../../shared/infrastructure/api_client.dart';
import '../domain/model/commands/record_allergy_command.dart';
import '../domain/model/commands/record_vaccination_command.dart';
import '../domain/model/medical_history.dart';
import '../domain/repositories/medical_history_repository.dart';
import 'assemblers/medical_history_assembler.dart';

/// Adaptador HTTP de Medical History.
class MedicalHistoryApi implements MedicalHistoryRepository {
  MedicalHistoryApi(this._client);

  final ApiClient _client;

  String _path(int petId) => '/pets/$petId/medical-history';

  @override
  Future<MedicalHistory> getHistory(int petId) async =>
      MedicalHistoryAssembler.fromJson(await _client.get(_path(petId)) as Map<String, dynamic>);

  @override
  Future<MedicalHistory> recordAllergy(RecordAllergyCommand command) async =>
      MedicalHistoryAssembler.fromJson(
        await _client.post(
          '${_path(command.petId)}/allergies',
          body: MedicalHistoryAssembler.allergyBody(command),
        ) as Map<String, dynamic>,
      );

  @override
  Future<MedicalHistory> recordVaccination(RecordVaccinationCommand command) async =>
      MedicalHistoryAssembler.fromJson(
        await _client.post(
          '${_path(command.petId)}/vaccinations',
          body: MedicalHistoryAssembler.vaccinationBody(command),
        ) as Map<String, dynamic>,
      );
}
