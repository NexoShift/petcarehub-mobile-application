import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../iam/application/iam_store.dart';
import '../../../shared/domain/api_error.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../../subscriptions/application/subscription_store.dart';
import '../../application/owner_assistant_store.dart';
import '../../domain/model/owner_explanation.dart';
import '../ai_error_messages.dart';
import '../widgets/chat_bubble.dart';

/// Chat del dueño con el asistente IA sobre su mascota (solo responde sobre ella).
class OwnerAssistantView extends StatefulWidget {
  const OwnerAssistantView({
    super.key,
    required this.petId,
    this.consultationId,
    this.embedded = false,
  });

  final int petId;

  /// Dentro de la pestaña "Asistente IA": sin barra propia (la pone la pestaña).
  final bool embedded;

  /// Si viene de una consulta, la pregunta se hace con esa consulta como contexto.
  final int? consultationId;

  static const suggestions = [
    '¿Qué significa su diagnóstico?',
    '¿Cómo le doy el tratamiento?',
    '¿Qué cuidados necesita en casa?',
  ];

  @override
  State<OwnerAssistantView> createState() => _OwnerAssistantViewState();
}

class _OwnerAssistantViewState extends State<OwnerAssistantView> {
  final _question = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final accountId = context.read<IamStore>().session?.accountId;
      final credits = context.read<SubscriptionStore>();
      await context.read<OwnerAssistantStore>().load(widget.petId);
      if (accountId != null) await credits.loadCredits(accountId);
      _scrollToEnd();
    });
  }

  @override
  void dispose() {
    _question.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send([String? text]) async {
    final question = (text ?? _question.text).trim();
    if (question.isEmpty) return;
    final store = context.read<OwnerAssistantStore>();
    final credits = context.read<SubscriptionStore>();
    final accountId = context.read<IamStore>().session?.accountId;
    final messenger = ScaffoldMessenger.of(context);
    _question.clear();
    _scrollToEnd();
    try {
      await store.ask(petId: widget.petId, question: question, consultationId: widget.consultationId);
      _scrollToEnd();
    } on ApiError catch (error) {
      _question.text = question;
      messenger.showSnackBar(SnackBar(content: Text(aiErrorMessage(error))));
    }
    if (accountId != null) await credits.loadCredits(accountId);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<OwnerAssistantStore>();
    final llm = context.watch<SubscriptionStore>().credits?.llm;
    final conversation = store.conversationOf(widget.petId);
    final error = store.errorOf(widget.petId);
    final text = Theme.of(context).textTheme;
    final exhausted = llm?.isExhausted ?? false;

    Widget body;
    if (conversation == null && error != null) {
      body = EmptyState(
        icon: Icons.wifi_off,
        title: 'No se pudo abrir el asistente',
        message: aiErrorMessage(error),
        actionLabel: 'Reintentar',
        onAction: () => store.load(widget.petId),
      );
    } else if (conversation == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        children: [
          if (conversation.isEmpty && !store.isAsking) _intro(text),
          for (final turn in conversation) ...[
            ChatBubble(text: turn.question, mine: true),
            ChatBubble(text: turn.answer, mine: false),
          ],
          if (store.pendingQuestion != null) ...[
            ChatBubble(text: store.pendingQuestion!, mine: true),
            const ChatBubble.typing(),
          ],
        ],
      );
    }

    final credits = llm == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              exhausted
                  ? 'Ya usaste las preguntas de este mes'
                  : 'Te quedan ${llm.available} de ${llm.limit} preguntas este mes',
              key: const Key('assistant.credits'),
              style: text.bodySmall?.copyWith(
                color: exhausted ? AppColors.danger : AppColors.textMuted,
              ),
            ),
          );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Asistente IA'),
              bottom: credits == null
                  ? null
                  : PreferredSize(preferredSize: const Size.fromHeight(28), child: credits),
            ),
      body: Column(
        children: [
          if (widget.embedded && credits != null) credits,
          if (widget.consultationId != null)
            Container(
              width: double.infinity,
              color: AppColors.turquoiseSoft,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Preguntas sobre la consulta N.° ${widget.consultationId}',
                style: text.bodySmall?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
              ),
            ),
          Expanded(child: body),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('assistant.question'),
                      controller: _question,
                      enabled: !store.isAsking && !exhausted,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: OwnerExplanation.maxQuestion,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Escribe tu pregunta sobre tu mascota',
                        counterText: '',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('assistant.send'),
                    tooltip: 'Enviar',
                    onPressed: store.isAsking || exhausted ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _intro(TextTheme text) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 24),
      const Icon(Icons.auto_awesome, size: 48, color: AppColors.turquoise),
      const SizedBox(height: 12),
      Text(
        'Pregunta sobre la salud de tu mascota',
        textAlign: TextAlign.center,
        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
      ),
      const SizedBox(height: 6),
      Text(
        'El asistente usa sus consultas y análisis para explicarte en palabras simples. '
        'Es orientativo: no reemplaza a tu veterinario.',
        textAlign: TextAlign.center,
        style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
      ),
      const SizedBox(height: 16),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final s in OwnerAssistantView.suggestions)
            ActionChip(label: Text(s), onPressed: () => _send(s)),
        ],
      ),
    ],
  );
}
