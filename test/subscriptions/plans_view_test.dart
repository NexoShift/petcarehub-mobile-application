import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/subscriptions/domain/model/subscription_status.dart';

import '../support/fakes.dart';

/// "Mi plan" de punta a punta con repositorios falsos (sin red ni Stripe).
void main() {
  late FakeAuthRepository auth;
  late FakeProfilesRepository profiles;
  late FakeSubscriptionsRepository subscriptions;
  late FakeLinkLauncher launcher;

  late FakeMedicalHistoryRepository medicalHistory;

  setUp(() {
    medicalHistory = FakeMedicalHistoryRepository();
    auth = FakeAuthRepository()
      ..addAccount('Secreta123', ownerSession())
      ..addAccount('Secreta123', clinicMemberSession());
    profiles = FakeProfilesRepository()
      ..petOwnersByUserId[1] = roberto
      ..clinicsByAccountId[20] = vetSur
      ..vetsByUserId[3] = drMendoza;
    subscriptions = FakeSubscriptionsRepository(active: false);
    launcher = FakeLinkLauncher();
  });

  Future<void> pumpApp(WidgetTester tester, {String token = 'jwt-owner'}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: token),
        authRepository: auth,
        profilesRepository: profiles,
        petsRepository: FakePetsRepository(),
        consultationsRepository: FakeConsultationsRepository(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: medicalHistory,
        subscriptionsRepository: subscriptions,
        aiAssistanceRepository: FakeAiAssistanceRepository(),
        linkLauncher: launcher,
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

  // "Mi plan" es una pestaña de la barra inferior del dueño.
  Future<void> openPlans(WidgetTester tester) async {
    await tapOn(tester, find.byKey(const Key('tab.4')));
  }

  testWidgets('el dueño elige un plan, paga en Stripe y al verificar queda activo', (tester) async {
    await pumpApp(tester);
    await openPlans(tester);

    expect(find.text('Aún no tienes un plan'), findsOneWidget);
    expect(find.text('Dueño Básico'), findsOneWidget);
    expect(find.text('Dueño Premium'), findsOneWidget);
    expect(find.text('Clínica Básico'), findsNothing);

    await tapOn(tester, find.byKey(const Key('plans.choose.PET_OWNER_PREMIUM')));
    expect(launcher.opened.single.toString(), 'https://checkout.stripe.com/c/pay/cs_test_1');
    expect(find.text('Falta completar el pago'), findsOneWidget);
    expect(find.text('Continuar pago'), findsOneWidget);

    // El webhook de Stripe activó la suscripción en el backend.
    subscriptions.current = subscriptionOf(ownerPremium);
    await tapOn(tester, find.byKey(const Key('plans.verify')));

    expect(find.text('¡Listo! Tu plan está activo.'), findsOneWidget);
    expect(find.text('Tu plan'), findsOneWidget);
    expect(find.byKey(const Key('plans.choose.PET_OWNER_BASIC')), findsNothing);
  });

  testWidgets('con el plan activo cancela la renovación tras confirmar', (tester) async {
    subscriptions.current = subscriptionOf(ownerBasic);
    await pumpApp(tester);
    await openPlans(tester);

    await tapOn(tester, find.byKey(const Key('plans.renewal')));
    await tapOn(tester, find.byKey(const Key('plans.renewal.confirm')));

    expect(subscriptions.calls, contains('cancel:true'));
    expect(find.text('Reanudar renovación'), findsOneWidget);
    expect(find.textContaining('No se renovará'), findsOneWidget);
  });

  testWidgets('si Stripe no está disponible lo explica en español', (tester) async {
    subscriptions.checkoutError = const ApiError(status: 503, message: 'Checkout is temporarily unavailable');
    await pumpApp(tester);
    await openPlans(tester);

    await tapOn(tester, find.byKey(const Key('plans.choose.PET_OWNER_BASIC')));
    expect(find.textContaining('Stripe no está disponible'), findsOneWidget);
    expect(subscriptions.current!.status, SubscriptionStatus.pending);
  });

  testWidgets('el veterinario agregado por la clínica no ve "Mi plan"', (tester) async {
    await pumpApp(tester, token: 'jwt-vet');
    expect(find.byKey(const Key('tab.4')), findsNothing);
    await tapOn(tester, find.byKey(const Key('profile.open')));
    expect(find.byKey(const Key('profile.plan')), findsNothing);
  });
}
