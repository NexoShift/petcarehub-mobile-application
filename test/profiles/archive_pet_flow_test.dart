import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/profiles/domain/model/species.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';

import '../support/clinical_exams_fakes.dart';
import '../support/fakes.dart';

/// Archivar y restaurar mascotas (backend 2.1.0) desde la app del dueño.
void main() {
  late FakePetsRepository pets;

  late FakeMedicalHistoryRepository medicalHistory;

  setUp(() {
    medicalHistory = FakeMedicalHistoryRepository();
    pets = FakePetsRepository()
      ..add(pet())
      ..add(pet(id: 2, name: 'Luna', species: Species.cat, code: 'PET-LUNA2345'));
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: 'jwt-owner'),
        authRepository: FakeAuthRepository()..addAccount('Secreta123', ownerSession()),
        profilesRepository: FakeProfilesRepository()..petOwnersByUserId[1] = roberto,
        petsRepository: pets,
        consultationsRepository: FakeConsultationsRepository(),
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

  testWidgets('el dueño archiva una mascota y luego la restaura', (tester) async {
    await pumpApp(tester);
    await tapOn(tester, find.text('Mis mascotas').last);
    await tapOn(tester, find.text('Max'));

    await tapOn(tester, find.byKey(const Key('pet.menu')));
    await tapOn(tester, find.byKey(const Key('pet.archive')));
    await tapOn(tester, find.byKey(const Key('pet.archive.confirm')));

    expect(pets.pets[1]!.isArchived, isTrue);
    expect(find.byKey(const Key('pet.archivedBanner')), findsOneWidget);
    expect(find.byTooltip('Editar'), findsNothing);

    // Sin cupo en el plan, el backend no deja restaurar.
    pets.nextError = const ApiError(status: 409, message: 'The maximum number of pets was reached');
    await tapOn(tester, find.byKey(const Key('pet.restore')));
    expect(find.textContaining('límite de tu plan'), findsOneWidget);
    expect(pets.pets[1]!.isArchived, isTrue);

    await tapOn(tester, find.byKey(const Key('pet.restore')));
    expect(pets.pets[1]!.isArchived, isFalse);
    expect(find.byKey(const Key('pet.archivedBanner')), findsNothing);
  });

  testWidgets('las archivadas se listan aparte y no salen en el inicio', (tester) async {
    await pets.archivePet(1);
    await pumpApp(tester);
    expect(find.text('Luna'), findsWidgets);
    expect(find.text('1 registrada'), findsOneWidget);

    await tapOn(tester, find.text('Mis mascotas').last);
    expect(find.text('Archivadas (1)'), findsOneWidget);
    await tapOn(tester, find.text('Archivadas (1)'));
    expect(find.text('Max'), findsOneWidget);
  });
}
