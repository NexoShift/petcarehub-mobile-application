import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../iam/application/iam_store.dart';
import '../../../shared/domain/api_error.dart';
import '../../../shared/domain/picked_image.dart';
import '../../../shared/infrastructure/image_picker_service.dart';
import '../../../shared/infrastructure/live_camera.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../subscriptions/application/subscription_store.dart';
import '../../application/vision_analysis_store.dart';
import '../../domain/model/vision_analysis.dart';
import '../ai_error_messages.dart';
import '../widgets/findings_image.dart';
import '../widgets/vision_analysis_card.dart';

/// Abre la cámara del análisis visual sobre la pantalla actual.
Future<void> openVisionCamera(
  BuildContext context, {
  required int petId,
  required List<VisionImageType> imageTypes,
  required VisionImageType initialType,
  int? consultationId,
}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => VisionCameraView(
          petId: petId,
          imageTypes: imageTypes,
          initialType: initialType,
          consultationId: consultationId,
        ),
      ),
    );

enum _Phase { starting, live, unavailable, analyzing, result }

/// Cámara del análisis visual dentro de la app.
///
/// La vista previa en vivo lleva un recuadro guía para encuadrar la lesión. Al
/// capturar, la foto se congela con un efecto de escaneo mientras el modelo la
/// analiza (cada análisis consume un crédito, por eso no se analiza cada cuadro
/// del video) y luego se dibujan las cajas reales que devolvió el modelo.
class VisionCameraView extends StatefulWidget {
  const VisionCameraView({
    super.key,
    required this.petId,
    this.imageTypes = const [VisionImageType.skin],
    VisionImageType? initialType,
    this.consultationId,
  }) : initialType = initialType ?? VisionImageType.skin;

  final int petId;
  final List<VisionImageType> imageTypes;
  final VisionImageType initialType;
  final int? consultationId;

  @override
  State<VisionCameraView> createState() => _VisionCameraViewState();
}

class _VisionCameraViewState extends State<VisionCameraView>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final LiveCamera _camera;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late VisionImageType _type = widget.initialType;
  _Phase _phase = _Phase.starting;
  bool _permissionDenied = false;
  bool _busy = false;
  bool _releasedInBackground = false;
  Uint8List? _photo;
  VisionAnalysis? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _camera = context.read<LiveCameraFactory>()();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  /// Las animaciones que se repiten se apagan si el sistema pide menos movimiento.
  void _syncAnimation() {
    final animate =
        !MediaQuery.disableAnimationsOf(context) && (_phase == _Phase.live || _phase == _Phase.analyzing);
    if (animate && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!animate && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  void _setPhase(_Phase phase) {
    if (!mounted) return;
    setState(() => _phase = phase);
    _syncAnimation();
  }

  Future<void> _start() async {
    _setPhase(_Phase.starting);
    try {
      await _camera.start();
      _setPhase(_Phase.live);
    } on CameraUnavailableException catch (error) {
      _permissionDenied = error.permissionDenied;
      _setPhase(_Phase.unavailable);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // La cámara se libera al salir de la app y se vuelve a abrir al regresar.
    if (state == AppLifecycleState.inactive && _phase == _Phase.live) {
      _releasedInBackground = true;
      _camera.dispose();
      _setPhase(_Phase.starting);
    } else if (state == AppLifecycleState.resumed && _releasedInBackground) {
      _releasedInBackground = false;
      _start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulse.dispose();
    _camera.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final image = await _camera.capture();
      await _analyze(image);
    } on Exception {
      _showMessage('No se pudo tomar la foto. Inténtalo otra vez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ImageSourceOption source) async {
    final image = await context.read<ImagePickerService>().pick(source);
    if (image == null || !mounted) return;
    await _analyze(image);
  }

  Future<void> _analyze(PickedImage image) async {
    final store = context.read<VisionAnalysisStore>();
    final credits = context.read<SubscriptionStore>();
    final accountId = context.read<IamStore>().session?.accountId;
    final previous = _phase;
    setState(() {
      _photo = image.bytes;
      _result = null;
      _error = null;
    });
    _setPhase(_Phase.analyzing);
    try {
      final analysis = await store.analyze(
        petId: widget.petId,
        imageType: _type,
        image: image,
        consultationId: widget.consultationId,
      );
      if (!mounted) return;
      _result = analysis;
      _setPhase(_Phase.result);
    } on ArgumentError {
      _showMessage('Solo se aceptan fotos JPG, PNG o WEBP de hasta 10 MB.');
      _setPhase(previous == _Phase.unavailable ? _Phase.unavailable : _Phase.live);
    } on ApiError catch (error) {
      if (!mounted) return;
      _error = aiErrorMessage(error);
      _setPhase(_Phase.result);
      // Si el modelo falló, el backend guarda el análisis como FAILED: se muestra en la lista.
      await store.load(widget.petId);
    }
    if (accountId != null) await credits.loadCredits(accountId);
  }

  void _retake() {
    setState(() {
      _photo = null;
      _result = null;
      _error = null;
    });
    _start();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final vision = context.watch<SubscriptionStore>().credits?.computerVision;
    final noCredits = vision != null && vision.isExhausted;
    final canShoot = !noCredits && !_busy;

    final Widget stage = switch (_phase) {
      _Phase.starting => const Center(child: CircularProgressIndicator(color: AppColors.turquoise)),
      _Phase.live => Stack(
          fit: StackFit.expand,
          children: [
            KeyedSubtree(key: const Key('visionCamera.preview'), child: _camera.buildPreview()),
            _GuideFrame(animation: _pulse, label: _type.label),
          ],
        ),
      _Phase.unavailable => _Unavailable(
          permissionDenied: _permissionDenied,
          onRetry: _start,
          onSystemCamera: canShoot ? () => _pick(ImageSourceOption.camera) : null,
        ),
      _Phase.analyzing => _Scanning(photo: _photo!, animation: _pulse),
      _Phase.result => _photo == null
          ? const SizedBox.shrink()
          : Center(
              child: FindingsImage(
                bytes: _photo!,
                findings: [for (final f in _result?.rankedFindings ?? const <VisionFinding>[]) if (f.hasLocation) f],
              ),
            ),
    };

    return Theme(
      data: Theme.of(context).copyWith(
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(
                title: widget.consultationId == null
                    ? 'Análisis visual IA'
                    : 'Análisis · Consulta N.° ${widget.consultationId}',
                credits: vision == null
                    ? null
                    : vision.limit == 0
                        ? 'Sin análisis en tu plan'
                        : '${vision.available} de ${vision.limit} análisis',
                creditsExhausted: noCredits,
              ),
              if (widget.imageTypes.length > 1 && _phase != _Phase.result)
                _TypeToggle(
                  types: widget.imageTypes,
                  selected: _type,
                  onChanged: _phase == _Phase.analyzing ? null : (type) => setState(() => _type = type),
                ),
              Expanded(child: stage),
              if (_phase == _Phase.result)
                _ResultPanel(
                  analysis: _result,
                  error: _error,
                  onRetake: noCredits ? null : _retake,
                  onDone: () => Navigator.of(context).pop(),
                )
              else
                _Controls(
                  hint: _phase == _Phase.analyzing
                      ? 'Analizando la imagen…'
                      : noCredits
                          ? 'Ya usaste los análisis de este mes'
                          : _type == VisionImageType.radiograph
                              ? 'Encuadra la radiografía completa, sin reflejos.'
                              : 'Centra la lesión en el recuadro, de cerca y con buena luz.',
                  onGallery: canShoot && _phase != _Phase.analyzing ? () => _pick(ImageSourceOption.gallery) : null,
                  onCapture: canShoot && _phase == _Phase.live ? _capture : null,
                  onSwitch: _phase == _Phase.live && _camera.canSwitch
                      ? () async {
                          await _camera.switchCamera();
                          if (mounted) setState(() {});
                        }
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.credits, required this.creditsExhausted});

  final String title;
  final String? credits;
  final bool creditsExhausted;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('visionCamera.close'),
            tooltip: 'Cerrar',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
          Expanded(
            child: Text(
              title,
              style: text.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
          if (credits != null)
            Container(
              key: const Key('visionCamera.credits'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (creditsExhausted ? AppColors.danger : AppColors.turquoise).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                credits!,
                style: text.labelSmall?.copyWith(
                  color: creditsExhausted ? AppColors.dangerSoft : AppColors.turquoise,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.types, required this.selected, required this.onChanged});

  final List<VisionImageType> types;
  final VisionImageType selected;
  final ValueChanged<VisionImageType>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        children: [
          for (final type in types)
            ChoiceChip(
              key: Key('visionCamera.type.${type.code}'),
              label: Text(type == VisionImageType.skin ? 'Piel' : type.label),
              selected: type == selected,
              onSelected: onChanged == null ? null : (_) => onChanged!(type),
              selectedColor: AppColors.turquoise,
              backgroundColor: Colors.white12,
              labelStyle: TextStyle(color: type == selected ? AppColors.navy : Colors.white),
              showCheckmark: false,
              side: BorderSide.none,
            ),
        ],
      ),
    );
  }
}

/// Recuadro guía sobre la vista previa: esquinas que laten suavemente.
class _GuideFrame extends StatelessWidget {
  const _GuideFrame({required this.animation, required this.label});

  final Animation<double> animation;
  final String label;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final side = (box.biggest.shortestSide * 0.72).clamp(120.0, 420.0);
          return Center(
            child: AnimatedBuilder(
              animation: animation,
              builder: (context, child) {
                // 0 → 1 → 0 a lo largo de cada ciclo.
                final t = 1 - (animation.value * 2 - 1).abs();
                return SizedBox.square(
                  key: const Key('visionCamera.guide'),
                  dimension: side * (1 + 0.03 * t),
                  child: CustomPaint(
                    painter: _CornersPainter(color: Color.lerp(Colors.white, AppColors.turquoise, t)!),
                    child: child,
                  ),
                );
              },
              child: Align(
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: const Offset(0, -28),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CornersPainter extends CustomPainter {
  _CornersPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final arm = size.shortestSide * 0.16;
    final w = size.width;
    final h = size.height;
    for (final (corner, dx, dy) in [
      (Offset.zero, 1.0, 1.0),
      (Offset(w, 0), -1.0, 1.0),
      (Offset(0, h), 1.0, -1.0),
      (Offset(w, h), -1.0, -1.0),
    ]) {
      canvas
        ..drawLine(corner, corner.translate(arm * dx, 0), paint)
        ..drawLine(corner, corner.translate(0, arm * dy), paint);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => oldDelegate.color != color;
}

/// La foto congelada con una línea que la recorre mientras el modelo trabaja.
class _Scanning extends StatelessWidget {
  const _Scanning({required this.photo, required this.animation});

  final Uint8List photo;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const Key('visionCamera.scanning'),
      fit: StackFit.expand,
      children: [
        Image.memory(photo, fit: BoxFit.contain, gaplessPlayback: true),
        const ColoredBox(color: Color(0x33032B59)),
        AnimatedBuilder(
          animation: animation,
          builder: (context, _) => Align(
            alignment: Alignment(0, animation.value * 2 - 1),
            child: Container(
              height: 3,
              decoration: const BoxDecoration(
                color: AppColors.turquoise,
                boxShadow: [BoxShadow(color: AppColors.turquoise, blurRadius: 16, spreadRadius: 2)],
              ),
            ),
          ),
        ),
        Align(
          alignment: const Alignment(0, 0.85),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.turquoise),
                ),
                SizedBox(width: 10),
                Text('Escaneando…', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.hint,
    required this.onGallery,
    required this.onCapture,
    required this.onSwitch,
  });

  final String hint;
  final VoidCallback? onGallery;
  final VoidCallback? onCapture;
  final VoidCallback? onSwitch;

  @override
  Widget build(BuildContext context) {
    Widget side({required Key key, required IconData icon, required String label, VoidCallback? onTap}) =>
        SizedBox(
          width: 76,
          child: TextButton(
            key: key,
            onPressed: onTap,
            style: TextButton.styleFrom(foregroundColor: Colors.white, disabledForegroundColor: Colors.white38),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(icon), const SizedBox(height: 4), Text(label, style: const TextStyle(fontSize: 12))],
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            hint,
            key: const Key('visionCamera.hint'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              side(
                key: const Key('visionCamera.gallery'),
                icon: Icons.photo_library_outlined,
                label: 'Galería',
                onTap: onGallery,
              ),
              Semantics(
                button: true,
                label: 'Tomar foto',
                child: GestureDetector(
                  key: const Key('visionCamera.capture'),
                  onTap: onCapture,
                  child: Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: onCapture == null ? Colors.white38 : Colors.white, width: 4),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: onCapture == null ? Colors.white24 : AppColors.turquoise,
                      ),
                      child: const Icon(Icons.center_focus_strong, color: AppColors.navy),
                    ),
                  ),
                ),
              ),
              side(
                key: const Key('visionCamera.switch'),
                icon: Icons.cameraswitch_outlined,
                label: 'Alternar',
                onTap: onSwitch,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.permissionDenied, required this.onRetry, required this.onSystemCamera});

  final bool permissionDenied;
  final VoidCallback onRetry;
  final VoidCallback? onSystemCamera;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      key: const Key('visionCamera.unavailable'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined, color: Colors.white70, size: 48),
            const SizedBox(height: 12),
            Text(
              permissionDenied ? 'Sin permiso para usar la cámara' : 'No se pudo abrir la cámara',
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              permissionDenied
                  ? 'Activa el permiso de cámara en los ajustes del teléfono, o elige una foto de la galería.'
                  : 'Puedes usar la cámara del teléfono o elegir una foto de la galería.',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton(
                  key: const Key('visionCamera.retry'),
                  onPressed: onRetry,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  child: const Text('Reintentar'),
                ),
                FilledButton.icon(
                  key: const Key('visionCamera.systemCamera'),
                  onPressed: onSystemCamera,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Cámara del teléfono'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// El resultado: el hallazgo principal, los demás y el aviso orientativo.
class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.analysis, required this.error, required this.onRetake, required this.onDone});

  final VisionAnalysis? analysis;
  final String? error;
  final VoidCallback? onRetake;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final analysis = this.analysis;
    final ranked = analysis?.rankedFindings ?? const <VisionFinding>[];
    final located = [for (final f in ranked) if (f.hasLocation) f];
    final top = ranked.isEmpty ? null : ranked.first;

    final Widget summary;
    if (error != null) {
      summary = Text(error!, style: text.bodyMedium?.copyWith(color: AppColors.danger));
    } else if (analysis == null || analysis.isFailed) {
      summary = Text(
        'No se pudo analizar esta imagen. No se descontó el crédito; intenta con otra foto.',
        style: text.bodyMedium?.copyWith(color: AppColors.danger),
      );
    } else if (top == null) {
      summary = Text(
        'El modelo no encontró hallazgos con suficiente confianza.',
        style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
      );
    } else {
      summary = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Hallazgo principal', style: text.labelMedium?.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  top.displayLabel,
                  key: const Key('visionCamera.topFinding'),
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: AppColors.navy),
                ),
              ),
              Text(
                '${top.confidencePercentage} %',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: AppColors.turquoise),
              ),
            ],
          ),
          Text(
            top.probable ? 'Probable · confianza del modelo' : 'Poco probable · confianza del modelo',
            style: text.bodySmall?.copyWith(color: top.probable ? AppColors.warning : AppColors.textMuted),
          ),
          if (ranked.length > 1) ...[
            const SizedBox(height: 12),
            for (final finding in ranked.skip(1))
              VisionFindingRow(
                finding: finding,
                color: finding.hasLocation ? findingColor(located.indexOf(finding)) : AppColors.navy,
              ),
          ],
        ],
      );
    }

    return Container(
      key: const Key('visionCamera.result'),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            summary,
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.turquoiseSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Aviso orientativo: señala posibles hallazgos para conversar con el veterinario. '
                'No es un diagnóstico.',
                key: const Key('visionCamera.disclaimer'),
                style: text.bodySmall?.copyWith(color: AppColors.navy),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('visionCamera.retake'),
                    onPressed: onRetake,
                    icon: const Icon(Icons.replay),
                    label: const Text('Nueva foto'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: const Key('visionCamera.done'),
                    onPressed: onDone,
                    child: const Text('Listo'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
