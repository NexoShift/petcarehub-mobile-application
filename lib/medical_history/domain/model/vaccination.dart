/// Vacuna aplicada por un veterinario.
class Vaccination {
  const Vaccination({
    required this.id,
    required this.vaccineName,
    required this.appliedOn,
    this.doseNumber,
    this.nextDoseOn,
    this.batchNumber,
    this.notes,
    this.veterinarianId,
    this.clinicId,
  });

  final int id;
  final String vaccineName;
  final int? doseNumber;
  final DateTime appliedOn;

  /// Refuerzo programado, si lo hay.
  final DateTime? nextDoseOn;
  final String? batchNumber;
  final String? notes;
  final int? veterinarianId;
  final int? clinicId;

  /// El refuerzo ya pasó y no hay una dosis posterior registrada.
  bool isBoosterDueAt(DateTime today) =>
      nextDoseOn != null && !nextDoseOn!.isAfter(DateTime(today.year, today.month, today.day));
}
