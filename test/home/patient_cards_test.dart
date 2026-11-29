import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/entities/treatment.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/consultation_status.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/treatment_status.dart';
import 'package:petcare_mobile_application/home/presentation/views/home_shell.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/profiles/domain/model/species.dart';

import '../support/fakes.dart';

/// Tarjetas de paciente del directorio (MM-13) con datos reales de tres
/// contextos: dueño (Profiles), consultas (Clinical Attention) y alergias (Medical History).
void main() {
  late FakePetsRepository pets;
  late FakeConsultationsRepository consultations;
  late FakeMedicalHistoryRepository medicalHistory;
  late FakeLinkLauncher launcher;

  final today = DateUtils.dateOnly(DateTime.now());

  setUp(() {
    pets = FakePetsRepository()
      ..add(pet())
      ..add(pet(id: 2, name: 'Luna', species: Species.cat, code: 'PET-LUNALUNA'))
      ..patientsByClinic[5] = [1, 2];
    consultations = FakeConsultationsRepository()
      ..add(
        consultation(
          id: 10,
          petId: 1,
          date: today.subtract(const Duration(days: 2)),
          diagnoses: [diagnosis()],
          assessments: [assessment(weightKg: 28.5)],
          treatments: [
            Treatment(
              id: 1,
              description: 'Amoxicilina + ácido clavulánico',
              instruction: 'Cada 12 horas con comida',
              startDate: today.subtract(const Duration(days: 2)),
              endDate: today.add(const Duration(days: 4)),
              status: TreatmentStatus.active,
              createdAt: today,
            ),
          ],
        ),
      )
      ..add(
        consultation(
          id: 11,
          petId: 2,
          reason: 'Control dermatológico',
          status: ConsultationStatus.created,
          date: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
      );
    medicalHistory = FakeMedicalHistoryRepository()..histories[1] = maxHistory();
    launcher = FakeLinkLauncher();
  });

  Future<void> pumpPatients(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: 'jwt-vet'),
        authRepository: FakeAuthRepository()..addAccount('Secreta123', clinicMemberSession()),
        profilesRepository: FakeProfilesRepository()
          ..petOwnersByUserId[1] = roberto
          ..clinicsByAccountId[20] = vetSur
          ..vetsByUserId[3] = drMendoza,
        petsRepository: pets,
        consultationsRepository: consultations,
        externalProfilesService: FakeExternalProfilesService(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: medicalHistory,
        subscriptionsRepository: FakeSubscriptionsRepository(),
        aiAssistanceRepository: FakeAiAssistanceRepository(),
        linkLauncher: launcher,
        imagePicker: FakeImagePicker(),
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab.${HomeShell.patientsBranch}')));
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder inCard(int petId, Finder finder) =>
      find.descendant(of: find.byKey(Key('patientCard.$petId')), matching: finder);

  testWidgets('la tarjeta muestra alergia, dueño, peso, última consulta y tratamiento', (tester) async {
    await pumpPatients(tester);

    // La alergia grave va primero.
    expect(inCard(1, find.text('Alergia: Penicilina')), findsOneWidget);
    expect(inCard(1, find.text('#PET-ABCDEFGH')), findsOneWidget);
    expect(inCard(1, find.text('Dueño: Roberto García')), findsOneWidget);
    expect(inCard(1, find.text('28.5 kg')), findsOneWidget);
    expect(inCard(1, find.textContaining('Última consulta:', findRichText: true)), findsOneWidget);
    expect(inCard(1, find.text('Día 3/7')), findsOneWidget);
    expect(inCard(1, find.textContaining('Próx. vacuna: Antirrábica')), findsOneWidget);
    expect(find.textContaining('2 pacientes registrados'), findsOneWidget);
  });

  testWidgets('el paciente en sala de espera muestra el motivo y el botón para iniciar', (tester) async {
    await pumpPatients(tester);

    expect(inCard(2, find.textContaining('En sala de espera · Hace 12 min')), findsOneWidget);
    expect(inCard(2, find.textContaining('Control dermatológico', findRichText: true)), findsOneWidget);
    expect(inCard(2, find.text('Iniciar consulta')), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('patientCard.consult.2')));
    expect(find.text('Consulta N.° 11'), findsOneWidget);
  });

  testWidgets('llama al dueño desde la tarjeta', (tester) async {
    await pumpPatients(tester);
    await tapOn(tester, find.byKey(const Key('patientCard.call.1')));
    expect(launcher.opened.single, Uri(scheme: 'tel', path: '+51987654321'));
  });

  testWidgets('"En atención" deja solo a los pacientes con consulta abierta', (tester) async {
    await pumpPatients(tester);
    expect(find.text('En atención (1)'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('patients.filter.open')));
    expect(find.byKey(const Key('patientCard.1')), findsNothing);
    expect(find.byKey(const Key('patientCard.2')), findsOneWidget);
  });

  testWidgets('busca también por el nombre del dueño', (tester) async {
    await pumpPatients(tester);
    await tester.enterText(find.byKey(const Key('patients.search')), 'garcía');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('patientCard.1')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('patients.search')), 'rocky');
    await tester.pumpAndSettle();
    expect(find.text('Ningún paciente coincide con la búsqueda.'), findsOneWidget);
  });

  testWidgets('sin consulta abierta ofrece una nueva para ese paciente', (tester) async {
    await pumpPatients(tester);
    await tapOn(tester, find.byKey(const Key('patientCard.consult.1')));
    expect(find.text('Nueva consulta'), findsOneWidget);
  });
}
