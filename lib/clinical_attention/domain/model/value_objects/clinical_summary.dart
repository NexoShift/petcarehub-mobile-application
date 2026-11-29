import '../aggregates/clinical_consultation.dart';
import '../entities/treatment.dart';
import 'consultation_status.dart';
import 'treatment_status.dart';

/// Tratamiento en curso con su avance: "Día 3 de 7".
class TreatmentProgress {
  const TreatmentProgress({
    required this.treatment,
    required this.consultation,
    required this.day,
    this.totalDays,
  });

  final Treatment treatment;

  /// La consulta donde se indicó (diagnóstico y recetas de ese plan).
  final ClinicalConsultation consultation;

  /// Día actual del tratamiento, desde 1.
  final int day;

  /// null si el tratamiento no tiene fecha de fin.
  final int? totalDays;

  /// De 0 a 1, o null si no hay fecha de fin.
  double? get fraction => totalDays == null ? null : (day / totalDays!).clamp(0, 1).toDouble();
}

/// Resumen clínico de una mascota sacado de sus consultas: lo que muestran las
/// tarjetas de paciente y el inicio del dueño. Todo sale de datos reales.
class ClinicalSummary {
  const ClinicalSummary({
    this.openConsultation,
    this.lastCompleted,
    this.activeTreatment,
    this.latestWeightKg,
  });

  /// Consulta programada o en curso (en la clínica pedida, si se indica).
  final ClinicalConsultation? openConsultation;

  /// Última consulta finalizada.
  final ClinicalConsultation? lastCompleted;

  /// El tratamiento activo que termina antes (o el más reciente si no tienen fin).
  final TreatmentProgress? activeTreatment;

  /// Peso de la última evaluación fisiológica registrada.
  final double? latestWeightKg;

  static ClinicalSummary of(List<ClinicalConsultation> consultations, {int? clinicId, DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final byDate = [...consultations]..sort((a, b) => b.date.compareTo(a.date));

    final open = byDate.where(
      (c) =>
          (c.status == ConsultationStatus.created || c.isInProgress) &&
          (clinicId == null || c.clinicId == clinicId),
    );
    // Primero la que está en curso; si no, la programada más antigua (llegó antes).
    final inProgress = open.where((c) => c.isInProgress).firstOrNull;
    final waiting = open.where((c) => c.status == ConsultationStatus.created).lastOrNull;

    final completed = byDate.where((c) => c.status == ConsultationStatus.completed).firstOrNull;

    TreatmentProgress? progress;
    for (final c in byDate) {
      for (final t in c.treatments) {
        if (t.status != TreatmentStatus.active) continue;
        final start = _dateOnly(t.startDate.toLocal());
        final end = t.endDate == null ? null : _dateOnly(t.endDate!.toLocal());
        if (start.isAfter(today) || (end != null && end.isBefore(today))) continue;
        final candidate = TreatmentProgress(
          treatment: t,
          consultation: c,
          day: today.difference(start).inDays + 1,
          totalDays: end == null ? null : end.difference(start).inDays + 1,
        );
        final current = progress;
        if (current == null ||
            (candidate.totalDays != null &&
                (current.totalDays == null ||
                    candidate.totalDays! - candidate.day < current.totalDays! - current.day))) {
          progress = candidate;
        }
      }
    }

    double? weight;
    DateTime? weighedAt;
    for (final c in consultations) {
      for (final a in c.physiologicalAssessments) {
        if (weighedAt == null || a.recordedAt.isAfter(weighedAt)) {
          weighedAt = a.recordedAt;
          weight = a.vitalSigns.weightKg;
        }
      }
    }

    return ClinicalSummary(
      openConsultation: inProgress ?? waiting,
      lastCompleted: completed,
      activeTreatment: progress,
      latestWeightKg: weight,
    );
  }

  static DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);
}
