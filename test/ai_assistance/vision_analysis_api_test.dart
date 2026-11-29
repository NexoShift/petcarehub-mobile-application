import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile_application/ai_assistance/domain/model/vision_analysis.dart';
import 'package:petcare_mobile_application/ai_assistance/infrastructure/ai_assistance_api.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/shared/domain/picked_image.dart';
import 'package:petcare_mobile_application/shared/infrastructure/api_client.dart';

void main() {
  AiAssistanceApi apiWith(MockClientHandler handler) => AiAssistanceApi(ApiClient(
        baseUrl: 'http://api.test/api/v1',
        tokenProvider: InMemorySessionStorage(),
        httpClient: MockClient(handler),
      ));

  const analysisJson = {
    'id': 9, 'petId': 1, 'consultationId': null, 'imageType': 'SKIN', 'status': 'COMPLETED',
    'modelId': 'skin/3', 'failureReason': null, 'requestedByRole': 'PET_OWNER',
    'imageUrl': '/api/v1/ai/vision-analyses/9/image', 'createdAt': '2026-11-27T10:00:00Z',
    'findings': [
      {'id': 1, 'label': 'alopecia', 'confidencePercentage': 31, 'probable': false, 'hasLocation': true,
       'left': 0.5, 'top': 0.5, 'width': 0.2, 'height': 0.1},
      {'id': 2, 'label': 'pleural_effusion', 'confidencePercentage': 77, 'probable': true, 'hasLocation': false,
       'left': null, 'top': null, 'width': null, 'height': null},
    ],
  };

  test('sube la foto como multipart con la mascota y el tipo de imagen', () async {
    final api = apiWith((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/ai/vision-analyses');
      expect(request.headers['content-type'], startsWith('multipart/form-data'));
      final body = latin1.decode(request.bodyBytes);
      expect(body, contains('name="petId"\r\n\r\n1'));
      expect(body, contains('name="imageType"\r\n\r\nSKIN'));
      expect(body, isNot(contains('name="consultationId"')));
      expect(body, contains('name="file"; filename="piel.jpg"'));
      expect(body, contains('content-type: image/jpeg'));
      return http.Response(jsonEncode(analysisJson), 201);
    });

    final analysis = await api.requestVisionAnalysis(
      petId: 1,
      imageType: VisionImageType.skin,
      image: PickedImage(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'piel.jpg', mimeType: 'image/jpeg'),
    );

    expect(analysis.isCompleted, isTrue);
    expect(analysis.requestedByOwner, isTrue);
    expect(analysis.rankedFindings.map((f) => f.id), [2, 1]);
    expect(analysis.findings.first.hasLocation, isTrue);
    expect(analysis.findings.last.hasLocation, isFalse);
    expect(analysis.findings.last.displayLabel, 'Efusión pleural');
    expect(analysis.findings.first.displayLabel, 'Alopecia');
    expect(analysis.probableFindings.single.id, 2);
  });

  test('lista los análisis de la mascota del más reciente al más antiguo', () async {
    final api = apiWith((request) async {
      expect(request.url.queryParameters['petId'], '1');
      return http.Response(
        jsonEncode([
          {...analysisJson, 'id': 1, 'createdAt': '2026-11-01T10:00:00Z'},
          {...analysisJson, 'id': 2, 'status': 'FAILED', 'createdAt': '2026-11-20T10:00:00Z'},
        ]),
        200,
      );
    });

    final analyses = await api.getVisionAnalyses(1);

    expect(analyses.map((a) => a.id), [2, 1]);
    expect(analyses.first.isFailed, isTrue);
  });

  test('descarga la imagen analizada por el backend', () async {
    final api = apiWith((request) async {
      expect(request.url.path, '/api/v1/ai/vision-analyses/9/image');
      return http.Response.bytes([7, 8, 9], 200);
    });
    expect(await api.getVisionImage(9), [7, 8, 9]);
  });
}
