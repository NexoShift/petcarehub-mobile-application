import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/medical_history/domain/model/allergy.dart';

import '../support/clinical_exams_fakes.dart';
import '../support/fakes.dart';

/// Historia médica desde la ficha de la mascota (dueño) y del paciente (vet).
void main() {
  late FakeMedicalHistoryRepository medicalHistory;
  late FakePetsRepository pets;

  setUp(() {
    medicalHistory = FakeMedicalHistoryRepository()..histories[1] = maxHistory();
    pets = FakePetsRepository()
      ..add(pet())
      ..patientsByClinic[5] = [1]
      ..clinicsByPet[1] = [vetSur];
  });

  Future<void> pumpApp(WidgetTester tester, String token) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: token),
        authRepository: FakeAuthRepository()
          ..addAccount('Secreta123', ownerSession())
          ..addAccount('Secreta123', clinicMemberSession()),
        profilesRepository: FakeProfilesRepository()
          ..petOwnersByUserId[1] = roberto
          ..clinicsByAccountId[20] = vetSur
          ..vetsByUserId[3] = drMendoza,
        petsRepository: pets,
        consultationsRepository: FakeConsultationsRepository(),
        externalProfilesService: FakeExternalProfilesService(),
        clinicalExamsRepository: FakeClinicalExamsRepository(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: medicalHistory,
        subscriptionsRepository: FakeSubscriptionsRepository(),
        aiAssistanceRepository: FakeAiAssistanceRepository(),
        linkLauncher: FakeLinkLauncher(),
        imagePicker: FakeImagePicker(),
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('el dueño ve alergias y vacunas, y agrega una alergia', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    await tapOn(tester, find.text('Mis mascotas').last);
    await tapOn(tester, find.text('Max'));
    expect(find.text('Penicilina'), findsOneWidget);
    expect(find.textContaining('próximo refuerzo 10 mar 2027'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('medicalHistory.section')));
    expect(find.text('Alergias (2)'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('history.addAllergy')));
    await tapOn(tester, find.byKey(const Key('historySheet.submit')));
    expect(find.text('Elige la gravedad de la alergia.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('allergy.allergen')), 'Pulgas');
    await tapOn(tester, find.byKey(const Key('allergy.severity.severe')));
    await tapOn(tester, find.byKey(const Key('historySheet.submit')));

    expect(medicalHistory.histories[1]!.allergies.last.severity, AllergySeverity.severe);
    expect(find.text('Alergias (3)'), findsOneWidget);

    // El dueño no registra vacunas: solo las ve.
    await tapOn(tester, find.text('Vacunas (1)'));
    expect(find.byKey(const Key('history.addVaccination')), findsNothing);
    expect(find.text('Antirrábica · dosis 1'), findsOneWidget);
  });

  testWidgets('el veterinario registra una vacuna en el historial del paciente', (tester) async {
    await pumpApp(tester, 'jwt-vet');
    await tapOn(tester, find.byKey(const Key('tab.5')));
    await tapOn(tester, find.text('Max'));
    await tapOn(tester, find.byKey(const Key('medicalHistory.section')));
    await tapOn(tester, find.text('Vacunas (1)'));

    await tapOn(tester, find.byKey(const Key('history.addVaccination')));
    await tester.enterText(find.byKey(const Key('vaccination.name')), 'Séxtuple');
    await tapOn(tester, find.byKey(const Key('historySheet.submit')));

    expect(medicalHistory.histories[1]!.vaccinations.last.vaccineName, 'Séxtuple');
    expect(find.text('Vacunas (2)'), findsOneWidget);
  });
}
