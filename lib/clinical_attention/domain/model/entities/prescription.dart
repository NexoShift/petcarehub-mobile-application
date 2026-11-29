/// Un medicamento de la receta.
class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.duration,
    this.indication,
  });

  final int id;
  final String name;

  /// "250 mg", "1 tableta".
  final String dosage;

  /// "Cada 12 horas".
  final String frequency;

  /// "7 días".
  final String duration;

  /// Indicación opcional ("Dar con comida").
  final String? indication;
}

/// Receta médica. Se emite con todos sus medicamentos y no se modifica después.
class Prescription {
  const Prescription({
    required this.id,
    required this.issuedAt,
    required this.medications,
    this.generalInstruction,
    this.prescribedByVeterinarianId,
  });

  final int id;
  final DateTime issuedAt;
  final String? generalInstruction;
  final List<Medication> medications;
  final int? prescribedByVeterinarianId;
}
