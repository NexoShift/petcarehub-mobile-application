/// Saldo de un tipo de crédito de IA en el periodo actual.
class CreditBalance {
  const CreditBalance({
    required this.limit,
    required this.reserved,
    required this.consumed,
    required this.available,
  });

  final int limit;

  /// Reservados por pedidos en curso (se confirman o se liberan).
  final int reserved;
  final int consumed;
  final int available;

  bool get isExhausted => available <= 0;
}

/// Créditos de IA del plan (GET /accounts/{id}/subscription/ai-credits).
class AiCredits {
  const AiCredits({
    required this.computerVision,
    required this.llm,
    this.periodEnd,
  });

  /// Análisis de imágenes.
  final CreditBalance computerVision;

  /// Preguntas al asistente (LLM).
  final CreditBalance llm;
  final DateTime? periodEnd;
}
