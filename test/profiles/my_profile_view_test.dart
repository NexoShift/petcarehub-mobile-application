import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';

import '../support/fakes.dart';

/// "Mi perfil" muestra los datos ordenados; el dueño los cambia en "Editar perfil".
void main() {
  late FakeProfilesRepository profiles;

  setUp(() {
    profiles = FakeProfilesRepository()
      ..petOwnersByUserId[1] = roberto
      ..clinicsByAccountId[20] = vetSur
      ..vetsByUserId[3] = drMendoza;
  });

  Future<void> openProfile(WidgetTester tester, String token) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: token),
        authRepository: FakeAuthRepository()
          ..addAccount('Secreta123', ownerSession())
          ..addAccount('Secreta123', clinicMemberSession()),
        profilesRepository: profiles,
        petsRepository: FakePetsRepository()
          ..add(pet())
          ..add(pet(id: 2, name: 'Luna', code: 'PET-LUNALUNA'))
          ..patientsByClinic[5] = [1],
        consultationsRepository: FakeConsultationsRepository(),
        externalProfilesService: FakeExternalProfilesService(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: FakeMedicalHistoryRepository(),
        subscriptionsRepository: FakeSubscriptionsRepository(),
        aiAssistanceRepository: FakeAiAssistanceRepository(),
        linkLauncher: FakeLinkLauncher(),
        imagePicker: FakeImagePicker(),
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.open')).first);
    await tester.pumpAndSettle();
  }

  testWidgets('el dueño ve sus datos ordenados, sin formulario', (tester) async {
    await openProfile(tester, 'jwt-owner');

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Dueño de mascota'), findsOneWidget);
    expect(find.byKey(const Key('profile.petsCount')), findsOneWidget);
    expect(find.text('2 mascotas registradas'), findsOneWidget);
    expect(find.text('+51 987 654 321'), findsOneWidget);
    expect(find.text('Masculino'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    expect(find.byKey(const Key('profile.edit')), findsOneWidget);
  });

  testWidgets('"Editar perfil" abre el formulario y al guardar vuelve con los datos nuevos', (tester) async {
    await openProfile(tester, 'jwt-owner');
    await tester.tap(find.byKey(const Key('profile.edit')));
    await tester.pumpAndSettle();

    expect(find.text('Editar perfil'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile.firstName')), 'Roberta');
    await tester.enterText(find.byKey(const Key('profile.phone')), '912345678');
    await tester.ensureVisible(find.byKey(const Key('profile.save')));
    await tester.tap(find.byKey(const Key('profile.save')));
    await tester.pumpAndSettle();

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Datos guardados'), findsOneWidget);
    expect(find.text('Roberta García'), findsOneWidget);
    expect(find.text('+51 912 345 678'), findsOneWidget);
  });

  testWidgets('el veterinario ve su colegiatura y su clínica, sin botón de editar', (tester) async {
    await openProfile(tester, 'jwt-vet');

    expect(find.text('Dr(a). Francisco Mendoza'), findsOneWidget);
    expect(find.text('Médico veterinario'), findsOneWidget);
    expect(find.byKey(const Key('profile.license')), findsOneWidget);
    expect(find.text('9841'), findsOneWidget);
    expect(find.text('Clínica VetSur'), findsOneWidget);
    expect(find.text('Sin registrar'), findsWidgets);
    expect(find.byKey(const Key('profile.edit')), findsNothing);
  });
}
