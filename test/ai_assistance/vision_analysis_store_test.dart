import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_application/ai_assistance/application/vision_analysis_store.dart';
import 'package:petcare_mobile_application/ai_assistance/domain/model/vision_analysis.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/domain/picked_image.dart';

import '../support/fakes.dart';

void main() {
  late FakeSubscriptionsRepository subscriptions;
  late FakeAiAssistanceRepository repository;
  late VisionAnalysisStore store;

  final photo = PickedImage(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'piel.jpg', mimeType: 'image/jpeg');

  setUp(() {
    subscriptions = FakeSubscriptionsRepository();
    repository = FakeAiAssistanceRepository(subscriptions: subscriptions);
    store = VisionAnalysisStore(repository: repository);
  });

  test('analiza la foto, la deja primera y guarda la imagen sin volver a bajarla', () async {
    await store.load(1);
    final analysis = await store.analyze(petId: 1, imageType: VisionImageType.skin, image: photo);

    expect(store.analysesOf(1)!.first.id, analysis.id);
    expect(store.find(1, analysis.id), same(analysis));
    expect(await store.imageOf(analysis.id), photo.bytes);
    expect(subscriptions.visionAvailable, 19);
    expect(store.isAnalyzing, isFalse);
  });

  test('rechaza formatos que no acepta el backend sin gastar créditos', () async {
    final gif = PickedImage(bytes: Uint8List(4), fileName: 'a.gif', mimeType: 'image/gif');
    expect(() => store.analyze(petId: 1, imageType: VisionImageType.skin, image: gif), throwsArgumentError);
    final big = PickedImage(bytes: Uint8List(VisionAnalysis.maxBytes + 1), fileName: 'a.jpg', mimeType: 'image/jpeg');
    expect(() => store.analyze(petId: 1, imageType: VisionImageType.skin, image: big), throwsArgumentError);
    expect(subscriptions.visionAvailable, 20);
  });

  test('sin créditos de visión lanza el 409', () async {
    subscriptions.visionAvailable = 0;
    await expectLater(
      store.analyze(petId: 1, imageType: VisionImageType.skin, image: photo),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 409)),
    );
    expect(store.isAnalyzing, isFalse);
  });

  test('pasa la consulta en curso del veterinario', () async {
    await store.analyze(petId: 1, imageType: VisionImageType.radiograph, image: photo, consultationId: 7);
    expect(repository.analyzedConsultations, [7]);
  });
}
