import 'allergy.dart';
import 'history_entry.dart';
import 'vaccination.dart';

/// Historia médica longitudinal de una mascota (agregado MedicalHistory).
///
/// El backend ya filtra lo que el usuario puede ver: el dueño ve todo; una
/// clínica ve lo suyo, o todo si el dueño le dio permiso.
class MedicalHistory {
  const MedicalHistory({
    required this.petId,
    this.allergies = const [],
    this.vaccinations = const [],
    this.entries = const [],
  });

  final int petId;
  final List<Allergy> allergies;
  final List<Vaccination> vaccinations;
  final List<HistoryEntry> entries;

  bool get isEmpty => allergies.isEmpty && vaccinations.isEmpty && entries.isEmpty;

  /// Alergias graves primero: son las que el veterinario debe ver de inmediato.
  List<Allergy> get allergiesBySeverity =>
      [...allergies]..sort((a, b) => b.severity.index.compareTo(a.severity.index));

  /// Vacunas de la más reciente a la más antigua.
  List<Vaccination> get vaccinationsByDate =>
      [...vaccinations]..sort((a, b) => b.appliedOn.compareTo(a.appliedOn));

  /// Línea de tiempo de lo más reciente a lo más antiguo.
  List<HistoryEntry> get timeline =>
      [...entries]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  /// Próximo refuerzo pendiente (el más cercano), o null.
  Vaccination? get nextBooster {
    final scheduled = vaccinations.where((v) => v.nextDoseOn != null).toList()
      ..sort((a, b) => a.nextDoseOn!.compareTo(b.nextDoseOn!));
    return scheduled.firstOrNull;
  }
}
