import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/theme/app_colors.dart';
import '../../domain/model/vision_analysis.dart';

/// La imagen analizada con las cajas de los hallazgos encima (fotos de piel).
///
/// Las cajas vienen normalizadas (0..1), así que se dibujan sobre el tamaño
/// real de la imagen, que se conoce al decodificarla.
class FindingsImage extends StatefulWidget {
  const FindingsImage({super.key, required this.bytes, required this.findings});

  final Uint8List bytes;
  final List<VisionFinding> findings;

  @override
  State<FindingsImage> createState() => _FindingsImageState();
}

class _FindingsImageState extends State<FindingsImage> {
  double? _aspectRatio;
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    if (!mounted) return;
    setState(() => _aspectRatio = info.image.width / info.image.height);
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(FindingsImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bytes != widget.bytes) _resolve();
  }

  void _resolve() {
    _stream?.removeListener(_listener);
    _stream = MemoryImage(widget.bytes).resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = _aspectRatio;
    final located = [for (final f in widget.findings) if (f.hasLocation) f];
    return AspectRatio(
      aspectRatio: ratio ?? 4 / 3,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(widget.bytes, fit: BoxFit.fill, gaplessPlayback: true),
            if (ratio != null)
              for (final (index, finding) in located.indexed)
                Positioned(
                  key: Key('vision.box.${finding.id}'),
                  left: finding.left!.clamp(0, 1) * box.maxWidth,
                  top: finding.top!.clamp(0, 1) * box.maxHeight,
                  width: finding.width!.clamp(0, 1) * box.maxWidth,
                  height: finding.height!.clamp(0, 1) * box.maxHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: findingColor(index), width: 2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: ColoredBox(
                        color: findingColor(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          child: Text(
                            '${finding.confidencePercentage} %',
                            style: const TextStyle(color: AppColors.surface, fontSize: 11),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Color de cada hallazgo, el mismo en la caja y en la lista.
Color findingColor(int index) => const [
      AppColors.turquoise,
      AppColors.warning,
      AppColors.danger,
      AppColors.deepBlue,
      AppColors.success,
    ][index % 5];
