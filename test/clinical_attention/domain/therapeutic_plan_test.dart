import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/clinical_attention_exception.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/commands/register_prescription_command.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/commands/register_treatment_command.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/consultation_status.dart';

import '../../support/clinical_fakes.dart';

Matcher throwsCode(ClinicalAttentionErrorCode code) =>
    throwsA(isA<ClinicalAttentionException>().having((e) => e.code, 'code', code));

MedicationItem amoxicilina({String name = 'Amoxicilina', String? indication}) => MedicationItem(
  name: name,
  dosage: '250 mg',
  frequency: 'Cada 12 horas',
  duration: '7 días',
  indication: indication,
);

void main() {
  group('tratamiento', () {
    test('recorta los textos y guarda solo la fecha', () {
      final command = RegisterTreatmentCommand(
        consultationId: 8,
        description: '  Baños medicados ',
        instruction: ' Dos veces por semana ',
        startDate: DateTime(2026, 11, 27, 15, 30),
      );
      expect(command.description, 'Baños medicados');
      expect(command.instruction, 'Dos veces por semana');
      expect(command.startDate, DateTime(2026, 11, 27));
      expect(command.endDate, isNull);
    });

    test('exige descripción e instrucción, y el fin no puede ser antes del inicio', () {
      expect(
        () => RegisterTreatmentCommand(
          consultationId: 8,
          description: ' ',
          instruction: 'x',
          startDate: DateTime(2026, 11, 27),
        ),
        throwsCode(ClinicalAttentionErrorCode.invalidRequest),
      );
      expect(
        () => RegisterTreatmentCommand(
          consultationId: 8,
          description: 'x',
          instruction: 'x' * 501,
          startDate: DateTime(2026, 11, 27),
        ),
        throwsCode(ClinicalAttentionErrorCode.invalidRequest),
      );
      expect(
        () => RegisterTreatmentCommand(
          consultationId: 8,
          description: 'x',
          instruction: 'x',
          startDate: DateTime(2026, 11, 27),
          endDate: DateTime(2026, 11, 26),
        ),
        throwsCode(ClinicalAttentionErrorCode.invalidTreatmentDates),
      );
      // El mismo día sí vale.
      RegisterTreatmentCommand(
        consultationId: 8,
        description: 'x',
        instruction: 'x',
        startDate: DateTime(2026, 11, 27, 18),
        endDate: DateTime(2026, 11, 27, 9),
      );
    });
  });

  group('receta', () {
    test('la indicación del medicamento y la instrucción general son opcionales', () {
      final command = RegisterPrescriptionCommand(
        consultationId: 8,
        medications: [amoxicilina(indication: '  ')],
        generalInstruction: ' ',
      );
      expect(command.medications.single.indication, isNull);
      expect(command.generalInstruction, isNull);
    });

    test('de 1 a 15 medicamentos, cada uno con sus datos obligatorios', () {
      expect(
        () => RegisterPrescriptionCommand(consultationId: 8, medications: const []),
        throwsCode(ClinicalAttentionErrorCode.invalidRequest),
      );
      expect(
        () => RegisterPrescriptionCommand(
          consultationId: 8,
          medications: List.generate(16, (i) => amoxicilina(name: 'M$i')),
        ),
        throwsCode(ClinicalAttentionErrorCode.invalidRequest),
      );
      expect(() => amoxicilina(name: ''), throwsCode(ClinicalAttentionErrorCode.invalidRequest));
      expect(() => amoxicilina(name: 'x' * 101), throwsCode(ClinicalAttentionErrorCode.invalidRequest));
    });
  });

  test('solo se prescribe con la consulta en curso', () {
    expect(consultation(status: ConsultationStatus.inProgress).canPrescribe, isTrue);
    expect(consultation(status: ConsultationStatus.created).canPrescribe, isFalse);
    expect(consultation().canPrescribe, isFalse);
  });
}
