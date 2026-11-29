import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/entities/prescription.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';

import '../support/clinical_exams_fakes.dart';
import '../support/fakes.dart';

/// El dueño pregunta al asistente IA sobre su mascota desde la app.
void main() {
  late FakeSubscriptionsRepository subscriptions;
  late FakeAiAssistanceRepository ai;
  late FakeConsultationsRepository consultations;

  setUp(() {
    consultations = FakeConsultationsRepository();
    subscriptions = FakeSubscriptionsRepository();
    ai = FakeAiAssistanceRepository(subscriptions: subscriptions);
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
        petsRepository: FakePetsRepository()..add(pet()),
        consultationsRepository: consultations,
        externalProfilesService: FakeExternalProfilesService(),
        clinicalExamsRepository: FakeClinicalExamsRepository(),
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

  Future<void> openAssistant(WidgetTester tester) async {
    await pumpApp(tester);
    await tapOn(tester, find.text('Mis mascotas').last);
    await tapOn(tester, find.text('Max'));
    await tapOn(tester, find.byKey(const Key('pet.assistant')));
  }

  testWidgets('pregunta, ve la respuesta y los créditos que le quedan', (tester) async {
    await openAssistant(tester);
    expect(find.text('Pregunta sobre la salud de tu mascota'), findsOneWidget);
    expect(find.text('Te quedan 50 de 50 preguntas este mes'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('assistant.question')), '¿Puede comer arroz?');
    await tapOn(tester, find.byKey(const Key('assistant.send')));

    expect(find.text('¿Puede comer arroz?'), findsOneWidget);
    expect(find.textContaining('Respuesta sobre la mascota 1'), findsOneWidget);
    expect(find.text('Te quedan 49 de 50 preguntas este mes'), findsOneWidget);
  });

  testWidgets('una sugerencia se envía como pregunta', (tester) async {
    await openAssistant(tester);
    await tapOn(tester, find.text('¿Qué cuidados necesita en casa?'));
    expect(ai.explanations.single.question, '¿Qué cuidados necesita en casa?');
  });

  testWidgets('sin créditos no deja escribir', (tester) async {
    subscriptions.llmAvailable = 0;
    await openAssistant(tester);
    expect(find.text('Ya usaste las preguntas de este mes'), findsOneWidget);
    final send = tester.widget<IconButton>(find.byKey(const Key('assistant.send')));
    expect(send.onPressed, isNull);
  });

  testWidgets('si la IA no está disponible avisa y conserva la pregunta', (tester) async {
    await openAssistant(tester);
    await tester.enterText(find.byKey(const Key('assistant.question')), 'Hola');
    ai.nextError = const ApiError(status: 503, message: 'AI provider unavailable');
    await tapOn(tester, find.byKey(const Key('assistant.send')));

    expect(find.textContaining('no está disponible'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Hola'), findsOneWidget);
  });

  testWidgets('desde el inicio abre tratamientos y pregunta a la IA sobre esa consulta', (tester) async {
    consultations.add(
      consultation(
        diagnoses: [diagnosis()],
        prescriptions: [
          Prescription(
            id: 4,
            issuedAt: DateTime(2026, 11, 27, 10),
            medications: const [
              Medication(id: 5, name: 'Amoxicilina', dosage: '250 mg', frequency: 'Cada 12 h', duration: '7 días'),
            ],
          ),
        ],
      ),
    );
    await pumpApp(tester);

    await tester.scrollUntilVisible(find.text('Tratamientos'), 200, scrollable: find.byType(Scrollable).first);
    await tapOn(tester, find.text('Tratamientos'));
    expect(find.text('Tratamientos y recetas'), findsOneWidget);
    expect(find.text('Amoxicilina · 250 mg'), findsOneWidget);

    await tapOn(tester, find.textContaining(' · ').first);
    await tapOn(tester, find.byKey(const Key('consultation.askAssistant')));
    expect(find.text('Preguntas sobre la consulta N.° 1'), findsOneWidget);

    await tapOn(tester, find.text('¿Cómo le doy el tratamiento?'));
    expect(ai.explanations.single.consultationId, 1);
  });

  testWidgets('el acceso rápido Explicar con IA abre el chat de la mascota', (tester) async {
    await pumpApp(tester);
    await tapOn(tester, find.text('Explicar con IA'));
    expect(find.text('Asistente IA'), findsOneWidget);
  });
}
