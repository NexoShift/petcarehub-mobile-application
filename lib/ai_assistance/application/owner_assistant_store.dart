import 'package:flutter/foundation.dart';

import '../../shared/domain/api_error.dart';
import '../domain/model/owner_explanation.dart';
import '../domain/repositories/ai_assistance_repository.dart';

/// Conversación del dueño con el asistente, por mascota.
class OwnerAssistantStore extends ChangeNotifier {
  OwnerAssistantStore({required this._repository});

  final AiAssistanceRepository _repository;

  final Map<int, List<OwnerExplanation>> _byPet = {};
  final Map<int, ApiError> _errors = {};
  String? _pendingQuestion;

  /// De la más antigua a la más reciente (orden de chat).
  List<OwnerExplanation>? conversationOf(int petId) => _byPet[petId];
  ApiError? errorOf(int petId) => _errors[petId];

  /// La pregunta enviada que aún espera respuesta (se muestra en el chat).
  String? get pendingQuestion => _pendingQuestion;
  bool get isAsking => _pendingQuestion != null;

  Future<void> load(int petId) async {
    _errors.remove(petId);
    try {
      _byPet[petId] = await _repository.getOwnerExplanations(petId);
    } on ApiError catch (error) {
      _errors[petId] = error;
    }
    notifyListeners();
  }

  /// Lanza el [ApiError] (sin créditos, sin plan, IA no disponible) para la vista.
  Future<OwnerExplanation> ask({
    required int petId,
    required String question,
    int? consultationId,
  }) async {
    final text = question.trim();
    if (text.isEmpty || text.length > OwnerExplanation.maxQuestion) {
      throw ArgumentError.value(question, 'question');
    }
    _pendingQuestion = text;
    notifyListeners();
    try {
      final answer = await _repository.askOwnerQuestion(
        petId: petId,
        question: text,
        consultationId: consultationId,
      );
      _byPet[petId] = [...?_byPet[petId], answer];
      return answer;
    } finally {
      _pendingQuestion = null;
      notifyListeners();
    }
  }

  void clear() {
    _byPet.clear();
    _errors.clear();
    _pendingQuestion = null;
    notifyListeners();
  }
}
