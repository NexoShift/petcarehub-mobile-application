import 'dart:typed_data';

import '../../shared/domain/picked_image.dart';
import '../../shared/infrastructure/api_client.dart';
import '../domain/model/owner_explanation.dart';
import '../domain/model/vision_analysis.dart';
import '../domain/repositories/ai_assistance_repository.dart';

/// Adaptador HTTP de AI Assistance.
class AiAssistanceApi implements AiAssistanceRepository {
  AiAssistanceApi(this._client);

  final ApiClient _client;

  static int? _int(dynamic value) => (value as num?)?.toInt();

  static OwnerExplanation explanation(Map<String, dynamic> json) => OwnerExplanation(
        id: _int(json['id']) ?? 0,
        petId: _int(json['petId']) ?? 0,
        consultationId: _int(json['consultationId']),
        question: json['question'] as String? ?? '',
        answer: json['answer'] as String? ?? '',
        model: json['model'] as String?,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );

  static double? _double(dynamic value) => (value as num?)?.toDouble();

  static VisionAnalysis visionAnalysis(Map<String, dynamic> json) => VisionAnalysis(
        id: _int(json['id']) ?? 0,
        petId: _int(json['petId']) ?? 0,
        consultationId: _int(json['consultationId']),
        imageType: VisionImageType.fromCode(json['imageType'] as String?),
        status: VisionAnalysisStatus.fromCode(json['status'] as String?),
        modelId: json['modelId'] as String?,
        failureReason: json['failureReason'] as String?,
        requestedByRole: json['requestedByRole'] as String?,
        findings: [
          for (final item in json['findings'] as List? ?? const [])
            _finding(item as Map<String, dynamic>),
        ],
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );

  static VisionFinding _finding(Map<String, dynamic> json) {
    final located = json['hasLocation'] == true;
    return VisionFinding(
      id: _int(json['id']) ?? 0,
      label: json['label'] as String? ?? '',
      confidencePercentage: _int(json['confidencePercentage']) ?? 0,
      probable: json['probable'] == true,
      left: located ? _double(json['left']) : null,
      top: located ? _double(json['top']) : null,
      width: located ? _double(json['width']) : null,
      height: located ? _double(json['height']) : null,
    );
  }

  @override
  Future<OwnerExplanation> askOwnerQuestion({
    required int petId,
    required String question,
    int? consultationId,
  }) async {
    final json = await _client.post(
      '/ai/owner-explanations',
      body: {'petId': petId, 'consultationId': consultationId, 'question': question.trim()},
    );
    return explanation(json as Map<String, dynamic>);
  }

  @override
  Future<List<OwnerExplanation>> getOwnerExplanations(int petId) async {
    final json = await _client.get('/ai/owner-explanations', query: {'petId': '$petId'});
    return [
      for (final item in json as List? ?? const []) explanation(item as Map<String, dynamic>),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<VisionAnalysis> requestVisionAnalysis({
    required int petId,
    required VisionImageType imageType,
    required PickedImage image,
    int? consultationId,
  }) async {
    final json = await _client.postMultipart(
      '/ai/vision-analyses',
      {'petId': '$petId', 'imageType': imageType.code, 'consultationId': consultationId?.toString()},
      files: {'file': image},
    );
    return visionAnalysis(json as Map<String, dynamic>);
  }

  @override
  Future<List<VisionAnalysis>> getVisionAnalyses(int petId) async {
    final json = await _client.get('/ai/vision-analyses', query: {'petId': '$petId'});
    return [
      for (final item in json as List? ?? const []) visionAnalysis(item as Map<String, dynamic>),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Uint8List> getVisionImage(int visionAnalysisId) =>
      _client.getBytes('/ai/vision-analyses/$visionAnalysisId/image');
}
