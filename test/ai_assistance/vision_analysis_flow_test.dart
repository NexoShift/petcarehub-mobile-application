import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/ai_assistance/presentation/widgets/findings_image.dart';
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
  late FakeLiveCamera camera;

  setUp(() {
    subscriptions = FakeSubscriptionsRepository();
    ai = FakeAiAssistanceRepository(subscriptions: subscriptions);
    consultations = FakeConsultationsRepository();
    final photo = PickedImage(
      bytes: Uint8List.fromList(FakeAiAssistanceRepository.pixel),
      fileName: 'piel.png',
      mimeType: 'image/png',
    );
    picker = FakeImagePicker()..next = photo;
    camera = FakeLiveCamera(photo: photo);
  });

  Future<void> pumpApp(WidgetTester tester, String token) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // Sin animaciones que se repiten (el recuadro guía de la cámara).
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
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
        liveCamera: () => camera,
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
    await tapOn(tester, find.byKey(const Key('visionCamera.capture')));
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
    expect(find.text('Análisis · Consulta N.° 8'), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('visionCamera.capture')));
    expect(ai.analyzedConsultations, [8]);
  });

  group('cámara dentro de la app', () {
    Future<void> openCamera(WidgetTester tester) async {
      await pumpApp(tester, 'jwt-owner');
      await tapOn(tester, find.text('Mis mascotas').last);
      await tapOn(tester, find.text('Max'));
      await tapOn(tester, find.byKey(const Key('pet.vision')));
      await tapOn(tester, find.byKey(const Key('vision.camera')));
    }

    testWidgets('muestra la vista previa con el recuadro guía y los créditos', (tester) async {
      await openCamera(tester);
      expect(find.byKey(const Key('fakeCamera.preview')), findsOneWidget);
      expect(find.byKey(const Key('visionCamera.guide')), findsOneWidget);
      expect(find.text('20 de 20 análisis'), findsOneWidget);
      // El dueño solo analiza piel: no elige tipo.
      expect(find.byKey(const Key('visionCamera.type.RADIOGRAPH')), findsNothing);
      expect(camera.starts, 1);
    });

    testWidgets('captura, dibuja la caja real y muestra el hallazgo principal', (tester) async {
      await openCamera(tester);
      await tapOn(tester, find.byKey(const Key('visionCamera.capture')));

      expect(camera.captures, 1);
      // La foto capturada con las cajas del modelo (se dibujan al decodificar la imagen).
      expect(find.byType(FindingsImage), findsOneWidget);
      expect(find.byKey(const Key('visionCamera.topFinding')), findsOneWidget);
      expect(find.text('Dermatitis'), findsOneWidget);
      expect(find.text('Probable · confianza del modelo'), findsOneWidget);
      expect(find.byKey(const Key('visionCamera.disclaimer')), findsOneWidget);
      expect(find.text('19 de 20 análisis'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('visionCamera.done')));
      // De vuelta, el análisis queda en la lista de la mascota.
      expect(find.text('Análisis de imagen con IA'), findsOneWidget);
      expect(find.byKey(const Key('vision.analysis.1')), findsOneWidget);
      expect(camera.disposed, isTrue);
    });

    testWidgets('"Nueva foto" vuelve a la cámara en vivo', (tester) async {
      await openCamera(tester);
      await tapOn(tester, find.byKey(const Key('visionCamera.capture')));
      await tapOn(tester, find.byKey(const Key('visionCamera.retake')));
      expect(find.byKey(const Key('fakeCamera.preview')), findsOneWidget);
      expect(camera.starts, 2);
    });

    testWidgets('alterna entre la cámara trasera y la frontal', (tester) async {
      await openCamera(tester);
      await tapOn(tester, find.byKey(const Key('visionCamera.switch')));
      expect(camera.switches, 1);
    });

    testWidgets('sin permiso de cámara ofrece la del teléfono o la galería', (tester) async {
      camera
        ..unavailable = true
        ..permissionDenied = true;
      await openCamera(tester);
      expect(find.text('Sin permiso para usar la cámara'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('visionCamera.gallery')));
      expect(find.text('Dermatitis'), findsOneWidget);
      expect(ai.analyses, hasLength(1));
    });

    testWidgets('el veterinario elige radiografía en la cámara', (tester) async {
      await pumpApp(tester, 'jwt-vet');
      await tapOn(tester, find.byKey(const Key('tab.5')));
      await tapOn(tester, find.text('Max'));
      await tapOn(tester, find.byKey(const Key('patient.vision')));
      await tapOn(tester, find.byKey(const Key('vision.camera')));

      await tapOn(tester, find.byKey(const Key('visionCamera.type.RADIOGRAPH')));
      expect(find.text('Encuadra la radiografía completa, sin reflejos.'), findsOneWidget);
      await tapOn(tester, find.byKey(const Key('visionCamera.capture')));
      expect(ai.analyses.single.imageType.code, 'RADIOGRAPH');
    });

    testWidgets('sin créditos no deja capturar', (tester) async {
      subscriptions.visionAvailable = 0;
      await pumpApp(tester, 'jwt-owner');
      await tapOn(tester, find.text('Mis mascotas').last);
      await tapOn(tester, find.text('Max'));
      await tapOn(tester, find.byKey(const Key('pet.vision')));
      // El botón de la pantalla ya está deshabilitado; la cámara tampoco captura.
      expect(tester.widget<ButtonStyleButton>(find.byKey(const Key('vision.camera'))).onPressed, isNull);
    });
  });
}
