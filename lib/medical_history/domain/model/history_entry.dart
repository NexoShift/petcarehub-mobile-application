/// Tipo de hito de la historia (HistoryEntryType del backend).
enum HistoryEntryType {
  consultationCompleted('CONSULTATION_COMPLETED', 'Consulta finalizada'),
  examResultValidated('EXAM_RESULT_VALIDATED', 'Resultado de examen validado');

  const HistoryEntryType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static HistoryEntryType fromApi(String? value) =>
      HistoryEntryType.values.where((t) => t.apiValue == value).firstOrNull ??
      HistoryEntryType.consultationCompleted;
}

/// Hito de la línea de tiempo. El backend lo crea solo, por eventos de
/// Clinical Attention y Clinical Exams; la app solo lo lee.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.type,
    required this.occurredAt,
    this.referenceId,
    this.consultationId,
    this.clinicId,
    this.veterinarianId,
    this.examType,
    this.summary,
  });

  final int id;
  final HistoryEntryType type;
  final int? referenceId;
  final int? consultationId;
  final int? clinicId;
  final int? veterinarianId;
  final String? examType;
  final String? summary;
  final DateTime occurredAt;
}
