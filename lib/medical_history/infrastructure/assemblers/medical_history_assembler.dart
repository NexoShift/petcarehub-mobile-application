import '../../domain/model/allergy.dart';
import '../../domain/model/commands/record_allergy_command.dart';
import '../../domain/model/commands/record_vaccination_command.dart';
import '../../domain/model/history_entry.dart';
import '../../domain/model/medical_history.dart';
import '../../domain/model/vaccination.dart';

/// JSON de Medical History ↔ dominio.
abstract final class MedicalHistoryAssembler {
  static MedicalHistory fromJson(Map<String, dynamic> json) => MedicalHistory(
    petId: _int(json['petId']) ?? 0,
    allergies: _list(json['allergies'], allergy),
    vaccinations: _list(json['vaccinations'], vaccination),
    entries: _list(json['entries'], entry),
  );

  static Allergy allergy(Map<String, dynamic> json) => Allergy(
    id: _int(json['id']) ?? 0,
    allergen: json['allergen'] as String? ?? '',
    reaction: json['reaction'] as String?,
    severity: AllergySeverity.fromApi(json['severity'] as String?),
    notes: json['notes'] as String?,
    reportedBy: ReporterType.fromApi(json['reportedBy'] as String?),
    recordedAt: _date(json['recordedAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
  );

  static Vaccination vaccination(Map<String, dynamic> json) => Vaccination(
    id: _int(json['id']) ?? 0,
    vaccineName: json['vaccineName'] as String? ?? '',
    doseNumber: _int(json['doseNumber']),
    appliedOn: _date(json['appliedOn']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    nextDoseOn: _date(json['nextDoseOn']),
    batchNumber: json['batchNumber'] as String?,
    notes: json['notes'] as String?,
    veterinarianId: _int(json['veterinarianId']),
    clinicId: _int(json['clinicId']),
  );

  static HistoryEntry entry(Map<String, dynamic> json) => HistoryEntry(
    id: _int(json['id']) ?? 0,
    type: HistoryEntryType.fromApi(json['type'] as String?),
    referenceId: _int(json['referenceId']),
    consultationId: _int(json['consultationId']),
    clinicId: _int(json['clinicId']),
    veterinarianId: _int(json['veterinarianId']),
    examType: json['examType'] as String?,
    summary: json['summary'] as String?,
    occurredAt: _date(json['occurredAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
  );

  static Map<String, Object?> allergyBody(RecordAllergyCommand command) => {
    'allergen': command.allergen,
    'reaction': command.reaction,
    'severity': command.severity.apiValue,
    'notes': command.notes,
  };

  static Map<String, Object?> vaccinationBody(RecordVaccinationCommand command) => {
    'vaccineName': command.vaccineName,
    'doseNumber': command.doseNumber,
    'appliedOn': localDate(command.appliedOn),
    'nextDoseOn': command.nextDoseOn == null ? null : localDate(command.nextDoseOn!),
    'batchNumber': command.batchNumber,
    'notes': command.notes,
  };

  /// LocalDate del backend: 2026-11-27.
  static String localDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static int? _int(dynamic value) => (value as num?)?.toInt();

  static DateTime? _date(dynamic value) => value == null ? null : DateTime.tryParse(value as String);

  static List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) map) => [
    for (final item in value as List? ?? const []) map(item as Map<String, dynamic>),
  ];
}
