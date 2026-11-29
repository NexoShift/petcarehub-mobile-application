/// Tipo de imagen. El dueño solo puede subir fotos de piel.
enum VisionImageType {
  skin('SKIN', 'Piel o lesión externa'),
  radiograph('RADIOGRAPH', 'Radiografía');

  const VisionImageType(this.code, this.label);

  final String code;
  final String label;

  static VisionImageType fromCode(String? code) =>
      values.firstWhere((t) => t.code == code, orElse: () => skin);
}

enum VisionAnalysisStatus {
  pending,
  processing,
  completed,
  failed;

  static VisionAnalysisStatus fromCode(String? code) =>
      values.firstWhere((s) => s.name.toUpperCase() == code, orElse: () => pending);
}

/// Un hallazgo del modelo. La caja viene normalizada (0..1) desde la esquina
/// superior izquierda y solo existe en fotos de piel.
class VisionFinding {
  const VisionFinding({
    required this.id,
    required this.label,
    required this.confidencePercentage,
    required this.probable,
    this.left,
    this.top,
    this.width,
    this.height,
  });

  final int id;
  final String label;
  final int confidencePercentage;

  /// Confianza de 50 % o más (regla del backend).
  final bool probable;
  final double? left;
  final double? top;
  final double? width;
  final double? height;

  bool get hasLocation => left != null && top != null && width != null && height != null;

  /// Nombre legible: traduce las clases conocidas y si no, quita los guiones bajos.
  String get displayLabel {
    final known = _labels[label.toLowerCase()];
    if (known != null) return known;
    final text = label.replaceAll(RegExp(r'[_-]+'), ' ').trim();
    return text.isEmpty ? label : text[0].toUpperCase() + text.substring(1);
  }

  static const _labels = {
    'no_finding': 'Sin hallazgos',
    'cardiomegaly': 'Cardiomegalia',
    'bronchial_pattern': 'Patrón bronquial',
    'alveolar_pattern': 'Patrón alveolar',
    'mass': 'Masa',
    'pleural_effusion': 'Efusión pleural',
  };
}

/// Análisis de imagen con IA (VisionAnalysisResource). Es orientativo: no es
/// un diagnóstico; lo confirma el veterinario.
class VisionAnalysis {
  const VisionAnalysis({
    required this.id,
    required this.petId,
    required this.imageType,
    required this.status,
    required this.findings,
    required this.createdAt,
    this.consultationId,
    this.modelId,
    this.failureReason,
    this.requestedByRole,
  });

  /// Límite del backend para la imagen del análisis.
  static const maxBytes = 10 * 1024 * 1024;

  final int id;
  final int petId;
  final int? consultationId;
  final VisionImageType imageType;
  final VisionAnalysisStatus status;
  final String? modelId;
  final String? failureReason;

  /// PET_OWNER o VETERINARIAN.
  final String? requestedByRole;
  final List<VisionFinding> findings;
  final DateTime createdAt;

  bool get isCompleted => status == VisionAnalysisStatus.completed;
  bool get isFailed => status == VisionAnalysisStatus.failed;
  bool get requestedByOwner => requestedByRole == 'PET_OWNER';

  /// Hallazgos de mayor a menor confianza.
  List<VisionFinding> get rankedFindings =>
      [...findings]..sort((a, b) => b.confidencePercentage.compareTo(a.confidencePercentage));

  List<VisionFinding> get probableFindings => rankedFindings.where((f) => f.probable).toList();
}
