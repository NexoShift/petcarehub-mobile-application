import 'package:petcare_mobile_application/medical_history/domain/model/allergy.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/commands/record_allergy_command.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/commands/record_vaccination_command.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/history_entry.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/medical_history.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/vaccination.dart';
import 'package:petcare_mobile_application/medical_history/domain/repositories/medical_history_repository.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';

/// Medical History en memoria.
class FakeMedicalHistoryRepository implements MedicalHistoryRepository {
  final Map<int, MedicalHistory> histories = {};
  ApiError? nextError;
  ReporterType reporter = ReporterType.owner;
  int _nextId = 200;

  void _throwIfQueued() {
    final error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
  }

  MedicalHistory _of(int petId) => histories[petId] ?? MedicalHistory(petId: petId);

  @override
  Future<MedicalHistory> getHistory(int petId) async {
    _throwIfQueued();
    return _of(petId);
  }

  @override
  Future<MedicalHistory> recordAllergy(RecordAllergyCommand command) async {
    _throwIfQueued();
    final h = _of(command.petId);
    return histories[command.petId] = MedicalHistory(
      petId: h.petId,
      allergies: [
        ...h.allergies,
        Allergy(
          id: _nextId++,
          allergen: command.allergen,
          reaction: command.reaction,
          severity: command.severity,
          notes: command.notes,
          reportedBy: reporter,
          recordedAt: DateTime(2026, 11, 27),
        ),
      ],
      vaccinations: h.vaccinations,
      entries: h.entries,
    );
  }

  @override
  Future<MedicalHistory> recordVaccination(RecordVaccinationCommand command) async {
    _throwIfQueued();
    final h = _of(command.petId);
    return histories[command.petId] = MedicalHistory(
      petId: h.petId,
      allergies: h.allergies,
      vaccinations: [
        ...h.vaccinations,
        Vaccination(
          id: _nextId++,
          vaccineName: command.vaccineName,
          doseNumber: command.doseNumber,
          appliedOn: command.appliedOn,
          nextDoseOn: command.nextDoseOn,
          batchNumber: command.batchNumber,
          veterinarianId: 7,
          clinicId: 5,
        ),
      ],
      entries: h.entries,
    );
  }
}

MedicalHistory maxHistory() => MedicalHistory(
  petId: 1,
  allergies: [
    Allergy(
      id: 1,
      allergen: 'Pollo',
      severity: AllergySeverity.moderate,
      reaction: 'Picazón',
      reportedBy: ReporterType.owner,
      recordedAt: DateTime(2026, 10, 1),
    ),
    Allergy(
      id: 2,
      allergen: 'Penicilina',
      severity: AllergySeverity.severe,
      reportedBy: ReporterType.veterinarian,
      recordedAt: DateTime(2026, 10, 2),
    ),
  ],
  vaccinations: [
    Vaccination(
      id: 3,
      vaccineName: 'Antirrábica',
      doseNumber: 1,
      appliedOn: DateTime(2026, 3, 10),
      nextDoseOn: DateTime(2027, 3, 10),
    ),
  ],
  entries: [
    HistoryEntry(
      id: 4,
      type: HistoryEntryType.consultationCompleted,
      consultationId: 1,
      summary: 'Pododermatitis alérgica',
      occurredAt: DateTime(2026, 10, 12),
    ),
  ],
);
