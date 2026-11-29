import 'value_objects/pending_item.dart';

/// Motivos por los que falla una operación de Clinical Attention. El texto que
/// ve el usuario está en presentation (clinical_error_messages.dart).
enum ClinicalAttentionErrorCode {
  invalidRequest,
  invalidVitalSigns,
  invalidCancellation,

  /// La fecha de fin del tratamiento es anterior a la de inicio.
  invalidTreatmentDates,
  petNotFound,
  petNotPatient,

  /// La mascota ya tiene una consulta abierta (creada o en curso): backend 2.1.0
  /// permite una sola a la vez.
  petHasOpenConsultation,

  /// El dueño archivó la mascota: no se abren consultas nuevas.
  petArchived,
  consultationNotFound,
  invalidConsultationState,
  incompleteConsultation,
  diagnosisConflict,
  notAllowed,
  sessionExpired,
  noConnection,
  unexpected,
}

/// Error de dominio. Las vistas nunca ven un ApiError ni un http.Response.
class ClinicalAttentionException implements Exception {
  const ClinicalAttentionException(this.code, {this.pendingItems = const []});

  final ClinicalAttentionErrorCode code;

  /// Lo que falta cuando [code] es `incompleteConsultation`.
  final List<PendingItem> pendingItems;

  @override
  String toString() => 'ClinicalAttentionException(${code.name})';
}
