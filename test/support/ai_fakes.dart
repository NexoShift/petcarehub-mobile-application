import 'package:petcare_mobile_application/ai_assistance/domain/model/owner_explanation.dart';
import 'package:petcare_mobile_application/ai_assistance/domain/repositories/ai_assistance_repository.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';

import 'subscriptions_fakes.dart';

/// AI Assistance en memoria. Si recibe [subscriptions], cada pregunta consume
/// un crédito LLM de ese fake y falla con 409 cuando no quedan, como el backend.
class FakeAiAssistanceRepository implements AiAssistanceRepository {
  FakeAiAssistanceRepository({this.subscriptions});

  final FakeSubscriptionsRepository? subscriptions;
  final List<OwnerExplanation> explanations = [];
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
}
