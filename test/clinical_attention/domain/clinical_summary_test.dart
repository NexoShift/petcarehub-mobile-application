import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/entities/treatment.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/clinical_summary.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/consultation_status.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/treatment_status.dart';

import '../../support/fakes.dart';

Treatment treatment({
  int id = 1,
  String description = 'Amoxicilina',
  required DateTime start,
  DateTime? end,
  TreatmentStatus status = TreatmentStatus.active,
}) => Treatment(
  id: id,
  description: description,
  instruction: 'Cada 12 horas',
  startDate: start,
  endDate: end,
  status: status,
  createdAt: start,
);

void main() {
  final today = DateTime(2026, 11, 29, 9);

  test('la consulta en curso tiene prioridad sobre la programada', () {
    final summary = ClinicalSummary.of([
      consultation(id: 1, status: ConsultationStatus.created),
      consultation(id: 2, status: ConsultationStatus.inProgress),
      consultation(id: 3),
    ], clinicId: 5, now: today);
    expect(summary.openConsultation!.id, 2);
    expect(summary.lastCompleted!.id, 3);
  });

  test('solo cuenta las consultas abiertas de la clínica pedida', () {
    final summary = ClinicalSummary.of([consultation(id: 1, status: ConsultationStatus.created)], clinicId: 99);
    expect(summary.openConsultation, isNull);
  });

  test('el tratamiento activo dice en qué día va', () {
    final summary = ClinicalSummary.of([
      consultation(treatments: [treatment(start: DateTime(2026, 11, 27), end: DateTime(2026, 12, 3))]),
    ], now: today);
    expect(summary.activeTreatment!.day, 3);
    expect(summary.activeTreatment!.totalDays, 7);
    expect(summary.activeTreatment!.fraction, closeTo(3 / 7, 0.001));
  });

  test('ignora los tratamientos terminados, suspendidos o que aún no empiezan', () {
    final summary = ClinicalSummary.of([
      consultation(
        treatments: [
          treatment(id: 1, start: DateTime(2026, 11, 1), end: DateTime(2026, 11, 10)),
          treatment(id: 2, start: DateTime(2026, 11, 20), status: TreatmentStatus.suspended),
          treatment(id: 3, start: DateTime(2026, 12, 5)),
        ],
      ),
    ], now: today);
    expect(summary.activeTreatment, isNull);
  });

  test('sin fecha de fin muestra solo el día', () {
    final summary = ClinicalSummary.of([
      consultation(treatments: [treatment(start: DateTime(2026, 11, 20))]),
    ], now: today);
    expect(summary.activeTreatment!.day, 10);
    expect(summary.activeTreatment!.totalDays, isNull);
  });

  test('el peso es el de la evaluación más reciente', () {
    final summary = ClinicalSummary.of([
      consultation(id: 1, assessments: [assessment(weightKg: 28.5, at: DateTime(2026, 11, 20))]),
      consultation(id: 2, assessments: [assessment(id: 2, weightKg: 27.9, at: DateTime(2026, 10, 1))]),
    ]);
    expect(summary.latestWeightKg, 28.5);
  });
}
