import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/picked_image.dart';

/// La cámara no se pudo abrir: no hay cámara, el usuario negó el permiso o el
/// navegador no la permite. La pantalla ofrece la galería en su lugar.
class CameraUnavailableException implements Exception {
  const CameraUnavailableException({this.permissionDenied = false});

  final bool permissionDenied;
}

/// Puerto de la cámara en vivo dentro de la app (vista previa, foto y cambio de
/// cámara). Las vistas no saben que existe el paquete camera, y en los tests se
/// reemplaza por un fake.
abstract interface class LiveCamera {
  /// Abre la cámara trasera. Lanza [CameraUnavailableException] si no se puede.
  Future<void> start();

  /// La imagen en vivo; solo después de [start].
  Widget buildPreview();

  /// Toma la foto (JPEG).
  Future<PickedImage> capture();

  /// Hay más de una cámara (trasera y frontal).
  bool get canSwitch;

  Future<void> switchCamera();

  Future<void> dispose();
}

/// Crea una cámara nueva para cada pantalla que la usa.
typedef LiveCameraFactory = LiveCamera Function();

/// Implementación con el paquete oficial camera (Android con CameraX, iOS y web).
class DeviceLiveCamera implements LiveCamera {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _index = 0;

  @override
  bool get canSwitch => _cameras.length > 1;

  @override
  Future<void> start() async {
    try {
      _cameras = await availableCameras();
    } on CameraException {
      throw const CameraUnavailableException();
    }
    if (_cameras.isEmpty) throw const CameraUnavailableException();
    final back = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
    _index = back < 0 ? 0 : back;
    await _open();
  }

  Future<void> _open() async {
    final previous = _controller;
    _controller = null;
    await previous?.dispose();
    final controller = CameraController(
      _cameras[_index],
      // Suficiente para el modelo y liviana para subirla (el backend acepta hasta 10 MB).
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
    } on CameraException catch (error) {
      await controller.dispose();
      throw CameraUnavailableException(
        permissionDenied: error.code.contains('AccessDenied') || error.code.contains('Permission'),
      );
    }
    _controller = controller;
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return const ColoredBox(color: Colors.black);
    // Llena la pantalla sin deformar la imagen (recorta los bordes que sobran).
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.previewSize?.height ?? 1080,
          height: controller.value.previewSize?.width ?? 1920,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  @override
  Future<PickedImage> capture() async {
    final controller = _controller;
    if (controller == null) throw const CameraUnavailableException();
    final file = await controller.takePicture();
    final name = file.name.isEmpty ? 'foto.jpg' : file.name;
    return PickedImage(
      bytes: await file.readAsBytes(),
      fileName: name,
      mimeType: file.mimeType ?? PickedImage.mimeTypeFor(name),
    );
  }

  @override
  Future<void> switchCamera() async {
    if (!canSwitch) return;
    _index = (_index + 1) % _cameras.length;
    await _open();
  }

  @override
  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
