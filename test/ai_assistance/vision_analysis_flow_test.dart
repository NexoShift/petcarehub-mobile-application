import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/consultation_status.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/domain/picked_image.dart';

import '../support/clinical_exams_fakes.dart';
import '../support/fakes.dart';

/// Análisis de imagen con IA desde la app: el dueño con fotos de piel y el
/// veterinario también con radiografías, desde la ficha o la consulta en curso.
void main() {
  late FakeSubscriptionsRepository subscriptions;
  late FakeAiAssistanceRepository ai;
  late FakeImagePicker picker;
  late FakeConsultationsRepository consultations;

  setUp(() {
    subscriptions = FakeSubscriptionsRepository();
    ai = FakeAiAssistanceRepository(subscriptions: subscriptions);
    consultations = FakeConsultationsRepository();
    picker = FakeImagePicker()
      ..next = PickedImage(
        bytes: Uint8List.fromList(FakeAiAssistanceRepository.pixel),
        fileName: 'piel.png',
        mimeType: 'image/png',
      );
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
        petsRepository: FakePetsRepository()
          ..add(pet())
          ..patientsByClinic[5] = [1]
          ..clinicsByPet[1] = [vetSur],
        consultationsRepository: consultations,
        externalProfilesService: FakeExternalProfilesService(),
        clinicalExamsRepository: FakeClinicalExamsRepository(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: FakeMedicalHistoryRepository(),
        subscriptionsRepository: subscriptions,
        aiAssistanceRepository: ai,
        linkLauncher: FakeLinkLauncher(),
        imagePicker: picker,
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

  testWidgets('el dueño analiza una foto de la piel y ve los hallazgos', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    await tapOn(tester, find.text('Mis mascotas').last);
    await tapOn(tester, find.text('Max'));
    await tapOn(tester, find.byKey(const Key('pet.vision')));

    expect(find.byKey(const Key('vision.disclaimer')), findsOneWidget);
    expect(find.text('Aún no hay análisis'), findsOneWidget);
    // El dueño no elige tipo: solo piel.
    expect(find.byKey(const Key('vision.type.SKIN')), findsNothing);
    expect(find.text('Te quedan 20 de 20 análisis este mes'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('vision.gallery')));

    expect(find.text('Dermatitis'), findsOneWidget);
    expect(find.text('82 %'), findsWidgets);
    expect(find.text('Probable'), findsOneWidget);
    expect(find.text('Te quedan 19 de 20 análisis este mes'), findsOneWidget);
    expect(ai.analyses.single.imageType.code, 'SKIN');
  });

  testWidgets('el acceso rápido del inicio abre el análisis visual', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    await tester.scrollUntilVisible(find.text('Análisis visual'), 200, scrollable: find.byType(Scrollable).first);
    await tapOn(tester, find.text('Análisis visual'));
    expect(find.text('Análisis de imagen con IA'), findsOneWidget);
  });

  testWidgets('sin créditos de visión no deja tomar la foto', (tester) async {
    subscriptions.visionAvailable = 0;
    await pumpApp(tester, 'jwt-owner');
    await tapOn(tester, find.text('Mis mascotas').last);
    await tapOn(tester, find.text('Max'));
    await tapOn(tester, find.byKey(const Key('pet.vision')));

    expect(find.text('Ya usaste los análisis de este mes'), findsOneWidget);
    final camera = tester.widget<ButtonStyleButton>(find.byKey(const Key('vision.camera')));
    expect(camera.onPressed, isNull);
  });

  testWidgets('si la foto no se puede evaluar lo explica', (tester) async {
    await pumpApp(tester, 'jwt-owner');
    await tapOn(tester, find.text('Mis mascotas').last);
    await tapOn(tester, find.text('Max'));
    await tapOn(tester, find.byKey(const Key('pet.vision')));

    ai.nextError = const ApiError(status: 422, message: 'Image is not evaluable');
    await tapOn(tester, find.byKey(const Key('vision.camera')));
    expect(find.textContaining('no se puede evaluar'), findsOneWidget);
  });

  testWidgets('el veterinario analiza una radiografía desde la ficha del paciente', (tester) async {
    await pumpApp(tester, 'jwt-vet');
    await tapOn(tester, find.byKey(const Key('tab.5')));
    await tapOn(tester, find.text('Max'));
    await tapOn(tester, find.byKey(const Key('patient.vision')));

    await tapOn(tester, find.byKey(const Key('vision.type.RADIOGRAPH')));
    await tapOn(tester, find.byKey(const Key('vision.gallery')));

    expect(ai.analyses.single.imageType.code, 'RADIOGRAPH');
    expect(find.text('El modelo no encontró hallazgos con suficiente confianza.'), findsOneWidget);
  });

  testWidgets('desde la consulta en curso el análisis queda asociado a ella', (tester) async {
    consultations.add(consultation(id: 8, status: ConsultationStatus.inProgress));
    await pumpApp(tester, 'jwt-vet');
    await tapOn(tester, find.text('Consultas'));
    await tapOn(tester, find.text('Max'));
    await tapOn(tester, find.text('Ver consulta en curso'));
    await tapOn(tester, find.byKey(const Key('workspace.vision')));

    expect(find.text('Analizar para la consulta N.° 8'), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('vision.camera')));
    expect(ai.analyzedConsultations, [8]);
  });
}
