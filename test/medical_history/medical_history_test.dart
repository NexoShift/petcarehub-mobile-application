import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/medical_history/application/medical_history_store.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/allergy.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/commands/medical_history_validation.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/commands/record_allergy_command.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/commands/record_vaccination_command.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/history_entry.dart';
import 'package:petcare_mobile_application/medical_history/infrastructure/medical_history_api.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/infrastructure/api_client.dart';

import '../support/medical_history_fakes.dart';

void main() {
  final today = DateTime(2026, 11, 27);

  group('commands', () {
    test('la alergia recorta textos y deja en null los opcionales vacíos', () {
      final command = RecordAllergyCommand(
        petId: 1,
        allergen: ' Pollo ',
        severity: AllergySeverity.moderate,
        reaction: ' ',
      );
      expect(command.allergen, 'Pollo');
      expect(command.reaction, isNull);
      expect(
        () => RecordAllergyCommand(petId: 1, allergen: '', severity: AllergySeverity.mild),
        throwsA(isA<MedicalHistoryValidationException>()),
      );
    });

    test('la vacuna no puede ser futura y el refuerzo va después de la aplicación', () {
      expect(
        () => RecordVaccinationCommand(petId: 1, vaccineName: 'Antirrábica', appliedOn: DateTime(2026, 11, 28), today: today),
        throwsA(isA<MedicalHistoryValidationException>()),
      );
      expect(
        () => RecordVaccinationCommand(
          petId: 1,
          vaccineName: 'Antirrábica',
          appliedOn: today,
          nextDoseOn: today,
          today: today,
        ),
        throwsA(isA<MedicalHistoryValidationException>()),
      );
      expect(
        () => RecordVaccinationCommand(petId: 1, vaccineName: 'x', appliedOn: today, doseNumber: 21, today: today),
        throwsA(isA<MedicalHistoryValidationException>()),
      );
      final ok = RecordVaccinationCommand(
        petId: 1,
        vaccineName: 'Antirrábica',
        appliedOn: DateTime(2026, 11, 27, 18),
        nextDoseOn: DateTime(2027, 11, 27),
        today: today,
      );
      expect(ok.appliedOn, today);
    });
  });

  test('el agregado ordena alergias por gravedad y encuentra el próximo refuerzo', () {
    final history = maxHistory();
    expect(history.allergiesBySeverity.first.allergen, 'Penicilina');
    expect(history.nextBooster!.vaccineName, 'Antirrábica');
    expect(history.isEmpty, isFalse);
  });

  group('API', () {
    late http.Request sent;
    MedicalHistoryApi api(Object body, {int status = 200}) => MedicalHistoryApi(
      ApiClient(
        baseUrl: 'http://api.test/api/v1',
        tokenProvider: InMemorySessionStorage(),
        httpClient: MockClient((request) async {
          sent = request;
          return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
        }),
      ),
    );

    const historyJson = {
      'petId': 1,
      'allergies': [
        {
          'id': 1, 'allergen': 'Pollo', 'reaction': 'Picazón', 'severity': 'SEVERE',
          'notes': null, 'reportedBy': 'VETERINARIAN', 'recordedAt': '2026-11-01T10:00:00Z',
        },
      ],
      'vaccinations': [
        {
          'id': 2, 'vaccineName': 'Séxtuple', 'doseNumber': 2, 'appliedOn': '2026-11-01',
          'nextDoseOn': '2027-11-01', 'batchNumber': 'L-55', 'notes': null,
          'veterinarianId': 7, 'clinicId': 5,
        },
      ],
      'entries': [
        {
          'id': 3, 'type': 'EXAM_RESULT_VALIDATED', 'referenceId': 9, 'consultationId': 8,
          'clinicId': 5, 'veterinarianId': 7, 'examType': 'LABORATORY',
          'summary': 'Hemograma normal', 'occurredAt': '2026-11-02T10:00:00Z',
        },
      ],
    };

    test('lee la historia completa', () async {
      final history = await api(historyJson).getHistory(1);
      expect(sent.url.path, '/api/v1/pets/1/medical-history');
      expect(history.allergies.single.severity, AllergySeverity.severe);
      expect(history.allergies.single.reportedBy, ReporterType.veterinarian);
      expect(history.vaccinations.single.nextDoseOn, DateTime(2027, 11, 1));
      expect(history.entries.single.type, HistoryEntryType.examResultValidated);
    });

    test('registra alergia y vacuna con el cuerpo del contrato', () async {
      await api(historyJson, status: 201).recordAllergy(
        RecordAllergyCommand(petId: 1, allergen: 'Pollo', severity: AllergySeverity.severe),
      );
      expect(sent.url.path, '/api/v1/pets/1/medical-history/allergies');
      expect(jsonDecode(sent.body), {'allergen': 'Pollo', 'reaction': null, 'severity': 'SEVERE', 'notes': null});

      await api(historyJson, status: 201).recordVaccination(
        RecordVaccinationCommand(
          petId: 1,
          vaccineName: 'Séxtuple',
          doseNumber: 2,
          appliedOn: DateTime(2026, 11, 1),
          nextDoseOn: DateTime(2027, 11, 1),
          batchNumber: 'L-55',
          today: today,
        ),
      );
      expect(sent.url.path, '/api/v1/pets/1/medical-history/vaccinations');
      expect(jsonDecode(sent.body), {
        'vaccineName': 'Séxtuple',
        'doseNumber': 2,
        'appliedOn': '2026-11-01',
        'nextDoseOn': '2027-11-01',
        'batchNumber': 'L-55',
        'notes': null,
      });
    });
  });

  group('store', () {
    test('carga una vez, guarda el error 403 y actualiza tras registrar', () async {
      final repository = FakeMedicalHistoryRepository()..histories[1] = maxHistory();
      final store = MedicalHistoryStore(repository: repository);

      repository.nextError = const ApiError(status: 403, message: 'denied');
      await store.load(1);
      expect(store.errorOf(1)!.isForbidden, isTrue);

      await store.load(1, force: true);
      expect(store.historyOf(1)!.allergies, hasLength(2));

      await store.recordAllergy(RecordAllergyCommand(petId: 1, allergen: 'Pulgas', severity: AllergySeverity.mild));
      expect(store.historyOf(1)!.allergies, hasLength(3));
      expect(store.isSaving, isFalse);
    });
  });
}
