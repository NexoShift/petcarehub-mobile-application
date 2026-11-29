import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/iam/domain/model/account_type.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';

import '../support/fakes.dart';

/// Entrar o registrarse con Google (POST /authentication/google-sign-in).
void main() {
  late FakeAuthRepository auth;
  late FakeProfilesRepository profiles;
  late FakeGoogleIdentity google;

  setUp(() {
    auth = FakeAuthRepository()
      ..addAccount('Secreta123', ownerSession())
      ..googleTokens['token-roberto'] = 'roberto@example.com'
      ..googleTokens['token-nueva'] = 'nueva@gmail.com';
    profiles = FakeProfilesRepository()..petOwnersByUserId[1] = roberto;
    google = FakeGoogleIdentity();
  });

  Future<void> pumpApp(WidgetTester tester, {bool withGoogle = true}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(),
        authRepository: auth,
        profilesRepository: profiles,
        petsRepository: FakePetsRepository(),
        consultationsRepository: FakeConsultationsRepository(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: FakeMedicalHistoryRepository(),
        subscriptionsRepository: FakeSubscriptionsRepository(),
        aiAssistanceRepository: FakeAiAssistanceRepository(),
        linkLauncher: FakeLinkLauncher(),
        imagePicker: FakeImagePicker(),
        googleIdentity: withGoogle ? google : null,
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

  testWidgets('con una cuenta existente entra directo al inicio', (tester) async {
    google.nextToken = 'token-roberto';
    await pumpApp(tester);
    await tapOn(tester, find.text('Iniciar Sesión'));
    await tapOn(tester, find.byKey(const Key('google.signIn')));

    expect(find.text('¡Hola, Roberto!'), findsOneWidget);
    expect(auth.googleAccountTypes, [null]);
  });

  testWidgets('la primera vez pregunta el perfil y lleva a completarlo', (tester) async {
    google.nextToken = 'token-nueva';
    await pumpApp(tester);
    await tapOn(tester, find.text('Iniciar Sesión'));
    await tapOn(tester, find.byKey(const Key('google.signIn')));

    expect(find.text('Es tu primera vez con Google'), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('google.type.petOwner')));

    expect(auth.googleAccountTypes, [null, AccountType.petOwner]);
    expect(find.text('Completa tu perfil'), findsOneWidget);
  });

  testWidgets('si cancela en Google no pasa nada', (tester) async {
    await pumpApp(tester);
    await tapOn(tester, find.text('Iniciar Sesión'));
    await tapOn(tester, find.byKey(const Key('google.signIn')));

    expect(auth.googleAccountTypes, isEmpty);
    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
  });

  testWidgets('un token que el backend rechaza muestra el error', (tester) async {
    google.nextToken = 'token-falso';
    await pumpApp(tester);
    await tapOn(tester, find.text('Iniciar Sesión'));
    await tapOn(tester, find.byKey(const Key('google.signIn')));

    expect(find.text('Google no pudo validar tu cuenta. Inténtalo de nuevo.'), findsOneWidget);
  });

  testWidgets('en el registro exige los términos y crea la cuenta con el perfil elegido', (tester) async {
    google.nextToken = 'token-nueva';
    await pumpApp(tester);
    await tapOn(tester, find.text('Comenzar'));
    await tapOn(tester, find.byKey(const Key('signUp.type.clinic')));

    await tapOn(tester, find.byKey(const Key('google.signIn')));
    expect(find.text('Debes aceptar los términos para continuar'), findsOneWidget);
    expect(auth.googleAccountTypes, isEmpty);

    await tapOn(tester, find.byKey(const Key('signUp.terms')));
    await tapOn(tester, find.byKey(const Key('google.signIn')));

    expect(auth.googleAccountTypes, [AccountType.clinic]);
    expect(find.text('Registra tu clínica'), findsOneWidget);
  });

  testWidgets('sin GOOGLE_WEB_CLIENT_ID no se ofrece Google', (tester) async {
    await pumpApp(tester, withGoogle: false);
    await tapOn(tester, find.text('Iniciar Sesión'));
    expect(find.text('Continuar con Google'), findsNothing);
  });

  testWidgets('al cerrar sesión también sale de Google', (tester) async {
    google.nextToken = 'token-roberto';
    await pumpApp(tester);
    await tapOn(tester, find.text('Iniciar Sesión'));
    await tapOn(tester, find.byKey(const Key('google.signIn')));
    await tapOn(tester, find.byKey(const Key('profile.open')).first);
    await tester.scrollUntilVisible(find.text('Cerrar sesión'), 200, scrollable: find.byType(Scrollable).first);
    await tapOn(tester, find.text('Cerrar sesión'));
    final confirm = find.widgetWithText(TextButton, 'Cerrar sesión');
    if (confirm.evaluate().isNotEmpty) await tapOn(tester, confirm.last);

    expect(google.signOuts, greaterThan(0));
  });
}
