import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/consultation_status.dart';
import 'package:petcare_mobile_application/home/presentation/views/home_shell.dart';
import 'package:petcare_mobile_application/iam/domain/model/account_type.dart';
import 'package:petcare_mobile_application/iam/domain/model/user_session.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';

import '../support/fakes.dart';

/// Barras inferiores por rol y las pestañas nuevas (Asistente IA, Mi plan,
/// Pacientes, Análisis IA), con repositorios falsos.
void main() {
  late FakeAuthRepository auth;
  late FakeProfilesRepository profiles;
  late FakePetsRepository pets;
  late FakeConsultationsRepository consultations;
  late FakeSubscriptionsRepository subscriptions;
  late FakeAiAssistanceRepository ai;

  setUp(() {
    auth = FakeAuthRepository()
      ..addAccount('Secreta123', ownerSession())
      ..addAccount('Secreta123', clinicMemberSession());
    profiles = FakeProfilesRepository()
      ..petOwnersByUserId[1] = roberto
      ..clinicsByAccountId[20] = vetSur
      ..vetsByUserId[3] = drMendoza;
    pets = FakePetsRepository()
      ..add(pet())
      ..add(pet(id: 2, name: 'Luna'))
      ..patientsByClinic[5] = [1, 2]
      ..clinicsByPet[1] = [vetSur];
    consultations = FakeConsultationsRepository();
    subscriptions = FakeSubscriptionsRepository();
    ai = FakeAiAssistanceRepository(subscriptions: subscriptions);
  });

  Future<void> pumpApp(WidgetTester tester, String token) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: token),
        authRepository: auth,
        profilesRepository: profiles,
        petsRepository: pets,
        consultationsRepository: consultations,
        externalProfilesService: FakeExternalProfilesService(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: FakeMedicalHistoryRepository(),
        subscriptionsRepository: subscriptions,
        aiAssistanceRepository: ai,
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

  List<String> labelsOf(UserSession session) => [for (final t in HomeShell.tabsFor(session)) t.label];

  group('pestañas por rol', () {
    test('dueño: Inicio, Mis mascotas, Asistente IA y Mi plan', () {
      expect(labelsOf(ownerSession()), ['Inicio', 'Mis mascotas', 'Asistente IA', 'Mi plan']);
    });

    test('veterinario: Inicio, Pacientes, Consultas y Análisis IA', () {
      expect(labelsOf(clinicMemberSession()), ['Inicio', 'Pacientes', 'Consultas', 'Análisis IA']);
    });

    test('titular de la clínica (también vet): agrega Mi plan', () {
      expect(labelsOf(clinicAdminSession()), ['Inicio', 'Pacientes', 'Consultas', 'Análisis IA', 'Mi plan']);
    });

    test('solo administrador: Pacientes y Mi plan', () {
      const admin = UserSession(
        userId: 9,
        accountId: 20,
        accountType: AccountType.clinic,
        email: 'admin@vetsur.pe',
        roles: ['ROLE_CLINIC_ADMIN'],
        mustChangePassword: false,
        token: 'jwt-admin',
      );
      expect(labelsOf(admin), ['Pacientes', 'Mi plan']);
    });
  });

  testWidgets('el dueño abre su perfil desde el avatar, no desde la barra', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    expect(find.text('Perfil'), findsNothing);
    await tapOn(tester, find.byKey(const Key('profile.open')));
    expect(find.text('Mi perfil'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Cerrar sesión'), 200);
    expect(find.text('Cerrar sesión'), findsOneWidget);
  });

  testWidgets('el dueño elige la mascota en la pestaña Asistente IA y le pregunta', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    await tapOn(tester, find.byKey(const Key('tab.${HomeShell.assistantBranch}')));
    expect(find.text('Asistente IA · Max'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('assistant.pet.2')));
    expect(find.text('Asistente IA · Luna'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('assistant.question')), '¿Por qué se rasca?');
    await tapOn(tester, find.byKey(const Key('assistant.send')));

    expect(ai.explanations.single.petId, 2);
    expect(find.text('¿Por qué se rasca?'), findsOneWidget);
  });

  testWidgets('el dueño ve "Mi plan" como pestaña', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    await tapOn(tester, find.byKey(const Key('tab.${HomeShell.myPlanBranch}')));
    expect(find.widgetWithText(AppBar, 'Mi plan'), findsOneWidget);
  });

  testWidgets('el inicio del vet muestra la sala de espera y la consulta en curso', (tester) async {
    consultations
      ..add(consultation(id: 41, petId: 1, reason: 'Control dermatológico', status: ConsultationStatus.created))
      ..add(consultation(id: 42, petId: 2, reason: 'Vómitos', status: ConsultationStatus.inProgress))
      ..add(consultation(id: 43, petId: 1, reason: 'Vacuna', date: DateTime.now()));
    await pumpApp(tester, 'jwt-vet');

    expect(find.text('En sala de espera'), findsOneWidget);
    expect(find.textContaining('Control dermatológico', findRichText: true), findsOneWidget);
    // Tarjetas de paciente: Max espera (Iniciar) y Luna está en consulta (Continuar).
    expect(find.descendant(of: find.byKey(const Key('patientCard.consult.1')), matching: find.text('Iniciar consulta')),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('patientCard.consult.2')), matching: find.text('Continuar')),
        findsOneWidget);
    final attended = find.descendant(of: find.byKey(const Key('vetHome.attended')), matching: find.text('1'));
    expect(attended, findsOneWidget);

    await tapOn(tester, find.byKey(const Key('patientCard.consult.2')));
    expect(find.text('Consulta N.° 42'), findsOneWidget);
  });

  testWidgets('el vet elige un paciente en "Análisis IA" y llega a su análisis', (tester) async {
    await pumpApp(tester, 'jwt-vet');
    await tapOn(tester, find.byKey(const Key('tab.${HomeShell.visionBranch}')));
    expect(find.text('Análisis visual IA'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('visionHub.search')), 'max');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('visionHub.patient.2')), findsNothing);
    await tapOn(tester, find.byKey(const Key('visionHub.patient.1')));
    expect(find.byKey(const Key('vision.type.RADIOGRAPH')), findsOneWidget);
  });
}
