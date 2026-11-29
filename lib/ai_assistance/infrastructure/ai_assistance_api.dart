import '../../shared/infrastructure/api_client.dart';
import '../domain/model/owner_explanation.dart';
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
}
