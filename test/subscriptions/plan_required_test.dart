import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscription_status.dart';
import 'package:petcare_mobile_application/subscriptions/presentation/subscription_error_messages.dart';

import '../support/fakes.dart';

void main() {
  group('planRestrictionMessage', () {
    test('traduce los rechazos del plan y deja pasar los demás errores', () {
      expect(
        planRestrictionMessage(const ApiError(status: 403, message: 'An active subscription is required')),
        contains('plan activo'),
      );
      expect(
        planRestrictionMessage(
          const ApiError(status: 409, message: 'The maximum number of pets for the plan was reached'),
        ),
        contains('límite de tu plan'),
      );
      expect(
        planRestrictionMessage(const ApiError(status: 409, message: 'No available credits for LLM')),
        contains('créditos de IA'),
      );
      expect(planRestrictionMessage(const ApiError(status: 409, message: 'Pet code already used')), isNull);
      expect(planRestrictionMessage(const ApiError(status: 403, message: 'Access denied')), isNull);
    });
  });

  late FakeAuthRepository auth;
  late FakeProfilesRepository profiles;
  late FakePetsRepository pets;
  late FakeSubscriptionsRepository subscriptions;

  late FakeMedicalHistoryRepository medicalHistory;

  setUp(() {
    medicalHistory = FakeMedicalHistoryRepository();
    auth = FakeAuthRepository()..addAccount('Secreta123', ownerSession());
    profiles = FakeProfilesRepository()..petOwnersByUserId[1] = roberto;
    pets = FakePetsRepository();
    subscriptions = FakeSubscriptionsRepository(active: false);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: 'jwt-owner'),
        authRepository: auth,
        profilesRepository: profiles,
        petsRepository: pets,
        consultationsRepository: FakeConsultationsRepository(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: medicalHistory,
        subscriptionsRepository: subscriptions,
        aiAssistanceRepository: FakeAiAssistanceRepository(),
        linkLauncher: FakeLinkLauncher(),
        imagePicker: FakeImagePicker(),
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sin plan el inicio invita a activarlo y lleva a Mi plan', (tester) async {
    await pumpApp(tester);
    expect(find.text('Activa tu plan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('plan.banner')));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes un plan'), findsOneWidget);
  });

  testWidgets('con el pago pendiente pide completarlo', (tester) async {
    subscriptions.current = subscriptionOf(ownerBasic, status: SubscriptionStatus.pending);
    await pumpApp(tester);
    expect(find.text('Completa el pago de tu plan'), findsOneWidget);
  });

  testWidgets('con plan activo no muestra el aviso', (tester) async {
    subscriptions.current = subscriptionOf(ownerBasic);
    await pumpApp(tester);
    expect(find.byKey(const Key('plan.banner')), findsNothing);
  });

  testWidgets('si el backend rechaza la mascota por el plan, lo explica y ofrece ver planes', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Registrar mascota'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('pet.name')), 'Toby');
    pets.nextError = const ApiError(status: 403, message: 'An active subscription is required');
    await tester.ensureVisible(find.byKey(const Key('pet.submit')));
    await tester.tap(find.byKey(const Key('pet.submit')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Necesitas un plan activo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pet.plans')));
    await tester.pumpAndSettle();
    expect(find.text('Mi plan'), findsOneWidget);
  });
}
