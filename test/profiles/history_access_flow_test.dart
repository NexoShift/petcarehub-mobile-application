import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';

import '../support/clinical_exams_fakes.dart';
import '../support/fakes.dart';

/// El dueño comparte el historial por horas desde la app; el vet solo ve el estado.
void main() {
  late FakeHistoryAccessRepository access;
  late FakePetsRepository pets;

  setUp(() {
    access = FakeHistoryAccessRepository()..patientOf[1] = {5};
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
        historyAccessRepository: access,
        medicalHistoryRepository: FakeMedicalHistoryRepository(),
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

  testWidgets('el dueño da acceso por 24 horas y luego lo revoca', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    await tapOn(tester, find.text('Mis mascotas').last);
    await tapOn(tester, find.text('Max'));

    expect(find.text('Solo ve sus propias consultas'), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('access.grant.5')));
    await tapOn(tester, find.byKey(const Key('access.hours.24')));

    expect(access.calls, ['grant:5:24']);
    expect(find.textContaining('Ve todo hasta el'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('access.revoke.5')));
    expect(access.calls.last, startsWith('revoke:'));
    expect(find.text('Solo ve sus propias consultas'), findsOneWidget);
  });

  testWidgets('el veterinario sin permiso ve el aviso para pedirlo al dueño', (tester) async {
    await pumpApp(tester, 'jwt-vet');
    await tapOn(tester, find.byKey(const Key('tab.5')));
    await tapOn(tester, find.text('Max'));
    expect(find.textContaining('pide permiso al dueño'), findsOneWidget);
    expect(find.byKey(const Key('access.grant.5')), findsNothing);
  });

  testWidgets('el veterinario con permiso ve hasta cuándo lo tiene', (tester) async {
    access.byPet[1] = [activeGrant()];
    await pumpApp(tester, 'jwt-vet');
    await tapOn(tester, find.byKey(const Key('tab.5')));
    await tapOn(tester, find.text('Max'));
    expect(find.textContaining('El dueño compartió el historial completo'), findsOneWidget);
  });
}
