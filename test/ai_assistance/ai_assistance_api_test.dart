import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile_application/ai_assistance/infrastructure/ai_assistance_api.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/infrastructure/api_client.dart';

void main() {
  AiAssistanceApi apiWith(MockClientHandler handler) => AiAssistanceApi(ApiClient(
        baseUrl: 'http://api.test/api/v1',
        tokenProvider: InMemorySessionStorage(),
        httpClient: MockClient(handler),
      ));

  http.Response jsonResponse(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  test('envía la pregunta del dueño con la consulta como contexto', () async {
    late Map<String, dynamic> sent;
    final api = apiWith((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/ai/owner-explanations');
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return jsonResponse({
        'id': 4, 'petId': 1, 'consultationId': 12, 'question': '¿Qué es la dermatitis?',
        'answer': 'Es una inflamación de la piel.', 'model': 'gpt-4o-mini',
        'createdAt': '2026-11-27T10:00:00Z',
      }, 201);
    });

    final answer = await api.askOwnerQuestion(petId: 1, consultationId: 12, question: '  ¿Qué es la dermatitis? ');

    expect(sent, {'petId': 1, 'consultationId': 12, 'question': '¿Qué es la dermatitis?'});
    expect(answer.answer, 'Es una inflamación de la piel.');
    expect(answer.consultationId, 12);
  });

  test('devuelve la conversación de la mascota de la más antigua a la más reciente', () async {
    final api = apiWith((request) async {
      expect(request.url.queryParameters['petId'], '1');
      return jsonResponse([
        {'id': 2, 'petId': 1, 'question': 'b', 'answer': 'B', 'createdAt': '2026-11-27T11:00:00Z'},
        {'id': 1, 'petId': 1, 'question': 'a', 'answer': 'A', 'createdAt': '2026-11-27T10:00:00Z'},
      ]);
    });

    final conversation = await api.getOwnerExplanations(1);

    expect(conversation.map((e) => e.id), [1, 2]);
  });

  test('propaga el 409 sin créditos como ApiError', () async {
    final api = apiWith((_) async => jsonResponse({'status': 409, 'message': 'No available credits for LLM'}, 409));

    expect(
      () => api.askOwnerQuestion(petId: 1, question: 'hola'),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 409)),
    );
  });
}
