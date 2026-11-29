import '../value_objects/treatment_status.dart';

/// Tratamiento que indica el veterinario a cargo (plan terapéutico).
class Treatment {
  const Treatment({
    required this.id,
    required this.description,
    required this.instruction,
    required this.startDate,
    required this.status,
    required this.createdAt,
    this.endDate,
    this.prescribedByVeterinarianId,
  });

  final int id;

  /// Qué se hace ("Baños con champú de clorhexidina").
  final String description;

  /// Cómo se hace ("Dos veces por semana, dejar actuar 10 minutos").
  final String instruction;
  final DateTime startDate;

  /// null: sin fecha de fin conocida.
  final DateTime? endDate;
  final TreatmentStatus status;
  final int? prescribedByVeterinarianId;
  final DateTime createdAt;
}
