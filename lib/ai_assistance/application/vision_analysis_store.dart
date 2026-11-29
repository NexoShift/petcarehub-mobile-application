import 'package:flutter/foundation.dart';

import '../../shared/domain/api_error.dart';
import '../../shared/domain/picked_image.dart';
import '../domain/model/vision_analysis.dart';
import '../domain/repositories/ai_assistance_repository.dart';

/// Análisis de imagen por mascota, con las imágenes ya descargadas en caché.
class VisionAnalysisStore extends ChangeNotifier {
  VisionAnalysisStore({required this._repository});

  final AiAssistanceRepository _repository;

  final Map<int, List<VisionAnalysis>> _byPet = {};
  final Map<int, ApiError> _errors = {};
  final Map<int, Future<Uint8List>> _images = {};
  bool _analyzing = false;

  /// Del más reciente al más antiguo.
  List<VisionAnalysis>? analysesOf(int petId) => _byPet[petId];
  ApiError? errorOf(int petId) => _errors[petId];
  bool get isAnalyzing => _analyzing;

  VisionAnalysis? find(int petId, int analysisId) {
    for (final analysis in _byPet[petId] ?? const <VisionAnalysis>[]) {
      if (analysis.id == analysisId) return analysis;
    }
    return null;
  }

  Future<void> load(int petId) async {
    _errors.remove(petId);
    try {
      _byPet[petId] = await _repository.getVisionAnalyses(petId);
    } on ApiError catch (error) {
      _errors[petId] = error;
    }
    notifyListeners();
  }

  /// Sube la foto y espera el resultado del modelo (unos segundos).
  /// Lanza [ArgumentError] si la imagen no es válida y [ApiError] si el backend la rechaza.
  Future<VisionAnalysis> analyze({
    required int petId,
    required VisionImageType imageType,
    required PickedImage image,
    int? consultationId,
  }) async {
    if (!image.isAllowedType) throw ArgumentError.value(image.mimeType, 'image', 'Formato no permitido');
    if (image.bytes.lengthInBytes > VisionAnalysis.maxBytes) {
      throw ArgumentError.value(image.fileName, 'image', 'Imagen demasiado pesada');
    }
    _analyzing = true;
    notifyListeners();
    try {
      final analysis = await _repository.requestVisionAnalysis(
        petId: petId,
        imageType: imageType,
        image: image,
        consultationId: consultationId,
      );
      _images[analysis.id] = Future.value(image.bytes);
      _byPet[petId] = [analysis, ...?_byPet[petId]];
      return analysis;
    } finally {
      _analyzing = false;
      notifyListeners();
    }
  }

  /// La imagen del análisis; se descarga una sola vez (si falla, se reintenta).
  Future<Uint8List> imageOf(int analysisId) {
    final cached = _images[analysisId];
    if (cached != null) return cached;
    final future = _repository.getVisionImage(analysisId);
    _images[analysisId] = future;
    future.then<void>((_) {}, onError: (Object _) {
      _images.remove(analysisId);
    });
    return future;
  }

  void clear() {
    _byPet.clear();
    _errors.clear();
    _images.clear();
    _analyzing = false;
    notifyListeners();
  }
}
