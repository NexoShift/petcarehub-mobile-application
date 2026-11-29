/// Una pregunta del dueño y la respuesta del asistente (OwnerExplanationResource).
///
/// El asistente solo responde sobre la mascota, con sus consultas y análisis
/// como contexto; es orientativo y no reemplaza al veterinario.
class OwnerExplanation {
  const OwnerExplanation({
    required this.id,
    required this.petId,
    required this.question,
    required this.answer,
    required this.createdAt,
    this.consultationId,
    this.model,
  });

  static const maxQuestion = 1000;

  final int id;
  final int petId;
  final int? consultationId;
  final String question;
  final String answer;
  final String? model;
  final DateTime createdAt;
}
