import 'dart:typed_data';

import '../../../shared/domain/picked_image.dart';
import '../model/owner_explanation.dart';
import '../model/vision_analysis.dart';

/// Puerto de AI Assistance. Cada pedido consume un crédito del plan.
abstract interface class AiAssistanceRepository {
  /// POST /ai/owner-explanations (solo PET_OWNER).
  Future<OwnerExplanation> askOwnerQuestion({
    required int petId,
    required String question,
    int? consultationId,
  });

  /// GET /ai/owner-explanations?petId=: la conversación anterior.
  Future<List<OwnerExplanation>> getOwnerExplanations(int petId);

  /// POST /ai/vision-analyses (multipart). Consume un crédito de visión.
  /// [consultationId] solo lo envía el veterinario, con la consulta en curso.
  Future<VisionAnalysis> requestVisionAnalysis({
    required int petId,
    required VisionImageType imageType,
    required PickedImage image,
    int? consultationId,
  });

  /// GET /ai/vision-analyses?petId=: los análisis de la mascota.
  Future<List<VisionAnalysis>> getVisionAnalyses(int petId);

  /// GET /ai/vision-analyses/{id}/image: la imagen analizada (pide token).
  Future<Uint8List> getVisionImage(int visionAnalysisId);
}
