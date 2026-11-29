import '../model/owner_explanation.dart';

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
}
