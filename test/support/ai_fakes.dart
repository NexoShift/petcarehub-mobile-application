import 'dart:typed_data';

import 'package:petcare_mobile_application/ai_assistance/domain/model/owner_explanation.dart';
import 'package:petcare_mobile_application/ai_assistance/domain/model/vision_analysis.dart';
import 'package:petcare_mobile_application/ai_assistance/domain/repositories/ai_assistance_repository.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/domain/picked_image.dart';

import 'subscriptions_fakes.dart';

/// AI Assistance en memoria. Si recibe [subscriptions], cada pedido consume
/// un crédito (LLM o visión) de ese fake y falla con 409 cuando no quedan, como el backend.
class FakeAiAssistanceRepository implements AiAssistanceRepository {
  FakeAiAssistanceRepository({this.subscriptions});

  final FakeSubscriptionsRepository? subscriptions;
  final List<OwnerExplanation> explanations = [];
  final List<VisionAnalysis> analyses = [];
  final List<int?> analyzedConsultations = [];

  /// Hallazgos que devuelve el próximo análisis.
  List<VisionFinding> nextFindings = const [
    VisionFinding(id: 1, label: 'dermatitis', confidencePercentage: 82, probable: true,
        left: 0.1, top: 0.2, width: 0.3, height: 0.25),
    VisionFinding(id: 2, label: 'alopecia', confidencePercentage: 34, probable: false,
        left: 0.5, top: 0.5, width: 0.2, height: 0.2),
  ];

  /// PNG de 1x1 que se devuelve como imagen analizada.
  static final pixel = Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0xDA, 0x63, 0xFC, 0xCF, 0xC0, 0x50,
    0x0F, 0x00, 0x04, 0x85, 0x01, 0x80, 0x84, 0xA9, 0x8C, 0x21, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
    0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);
  ApiError? nextError;
  int _nextId = 1;

  void _throwIfQueued() {
    final error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
  }

  @override
  Future<OwnerExplanation> askOwnerQuestion({
    required int petId,
    required String question,
    int? consultationId,
  }) async {
    _throwIfQueued();
    final credits = subscriptions;
    if (credits != null) {
      if (!(credits.current?.isActive ?? false)) throw const ApiError(status: 403, message: 'An active subscription is required');
      if (credits.llmAvailable <= 0) throw const ApiError(status: 409, message: 'No available credits for LLM');
      credits.llmAvailable--;
    }
    final answer = OwnerExplanation(
      id: _nextId++,
      petId: petId,
      consultationId: consultationId,
      question: question,
      answer: 'Respuesta sobre la mascota $petId: $question',
      model: 'gpt-test',
      createdAt: DateTime(2026, 11, 27, 10, explanations.length),
    );
    explanations.add(answer);
    return answer;
  }

  @override
  Future<List<OwnerExplanation>> getOwnerExplanations(int petId) async {
    _throwIfQueued();
    return explanations.where((e) => e.petId == petId).toList();
  }

  @override
  Future<VisionAnalysis> requestVisionAnalysis({
    required int petId,
    required VisionImageType imageType,
    required PickedImage image,
    int? consultationId,
  }) async {
    _throwIfQueued();
    final credits = subscriptions;
    if (credits != null) {
      if (!(credits.current?.isActive ?? false)) {
        throw const ApiError(status: 403, message: 'An active subscription is required');
      }
      if (credits.visionAvailable <= 0) {
        throw const ApiError(status: 409, message: 'No available credits for COMPUTER_VISION');
      }
      credits.visionAvailable--;
    }
    analyzedConsultations.add(consultationId);
    final analysis = VisionAnalysis(
      id: _nextId++,
      petId: petId,
      consultationId: consultationId,
      imageType: imageType,
      status: VisionAnalysisStatus.completed,
      modelId: 'skin-test/1',
      requestedByRole: consultationId == null ? 'PET_OWNER' : 'VETERINARIAN',
      findings: imageType == VisionImageType.skin ? nextFindings : const [],
      createdAt: DateTime(2026, 11, 27, 11, analyses.length),
    );
    analyses.insert(0, analysis);
    return analysis;
  }

  @override
  Future<List<VisionAnalysis>> getVisionAnalyses(int petId) async {
    _throwIfQueued();
    return analyses.where((a) => a.petId == petId).toList();
  }

  @override
  Future<Uint8List> getVisionImage(int visionAnalysisId) async => pixel;
}

