/// Gravedad de la alergia (AllergySeverity del backend).
enum AllergySeverity {
  mild('MILD', 'Leve'),
  moderate('MODERATE', 'Moderada'),
  severe('SEVERE', 'Grave');

  const AllergySeverity(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AllergySeverity fromApi(String? value) =>
      AllergySeverity.values.where((s) => s.apiValue == value).firstOrNull ?? AllergySeverity.mild;
}

/// Quién reportó la alergia: el dueño o un veterinario.
enum ReporterType {
  owner('OWNER', 'Reportada por el dueño'),
  veterinarian('VETERINARIAN', 'Registrada por un veterinario');

  const ReporterType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReporterType fromApi(String? value) =>
      ReporterType.values.where((r) => r.apiValue == value).firstOrNull ?? ReporterType.owner;
}

/// Alergia conocida de la mascota. Se registra y no se borra (historia longitudinal).
class Allergy {
  const Allergy({
    required this.id,
    required this.allergen,
    required this.severity,
    required this.reportedBy,
    required this.recordedAt,
    this.reaction,
    this.notes,
  });

  final int id;
  final String allergen;
  final String? reaction;
  final AllergySeverity severity;
  final String? notes;
  final ReporterType reportedBy;
  final DateTime recordedAt;
}
