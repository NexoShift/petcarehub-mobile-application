import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_application/ai_assistance/application/owner_assistant_store.dart';
import 'package:petcare_mobile_application/ai_assistance/presentation/ai_error_messages.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';

import '../support/fakes.dart';

void main() {
  late FakeSubscriptionsRepository subscriptions;
  late FakeAiAssistanceRepository repository;
  late OwnerAssistantStore store;

  setUp(() {
    subscriptions = FakeSubscriptionsRepository();
    repository = FakeAiAssistanceRepository(subscriptions: subscriptions);
    store = OwnerAssistantStore(repository: repository);
  });

  test('carga la conversación y agrega cada respuesta al final', () async {
    await store.load(1);
    expect(store.conversationOf(1), isEmpty);

    final answer = await store.ask(petId: 1, question: ' ¿Come bien? ');

    expect(answer.question, '¿Come bien?');
    expect(store.conversationOf(1)!.single.id, answer.id);
    expect(store.isAsking, isFalse);
    expect(subscriptions.llmAvailable, 49);
  });

  test('muestra la pregunta pendiente mientras espera la respuesta', () async {
    await store.load(1);
    final pending = <String?>[];
    store.addListener(() => pending.add(store.pendingQuestion));

    await store.ask(petId: 1, question: 'Hola');

    expect(pending, ['Hola', null]);
  });

  test('sin créditos lanza el 409 y no cambia la conversación', () async {
    await store.load(1);
    subscriptions.llmAvailable = 0;

    await expectLater(store.ask(petId: 1, question: 'Hola'), throwsA(isA<ApiError>()));

    expect(store.conversationOf(1), isEmpty);
    expect(store.isAsking, isFalse);
  });

  test('rechaza preguntas vacías o demasiado largas sin llamar al backend', () async {
    expect(() => store.ask(petId: 1, question: '   '), throwsArgumentError);
    expect(() => store.ask(petId: 1, question: 'a' * 1001), throwsArgumentError);
    expect(repository.explanations, isEmpty);
  });

  test('guarda el error de carga por mascota', () async {
    repository.nextError = const ApiError(status: 503, message: 'AI provider unavailable');
    await store.load(1);
    expect(store.errorOf(1)?.status, 503);
    expect(store.conversationOf(1), isNull);
  });

  test('traduce los errores de IA', () {
    expect(aiErrorMessage(const ApiError(status: 409, message: 'No available credits for LLM')), contains('créditos'));
    expect(aiErrorMessage(const ApiError(status: 503, message: 'x')), contains('no está disponible'));
  });
}
