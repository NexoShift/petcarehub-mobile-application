import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../iam/application/iam_store.dart';
import '../../../shared/domain/api_error.dart';
import '../../../shared/infrastructure/image_picker_service.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../../subscriptions/application/subscription_store.dart';
import '../../application/vision_analysis_store.dart';
import '../../domain/model/vision_analysis.dart';
import '../ai_error_messages.dart';
import '../widgets/vision_analysis_card.dart';
import 'vision_camera_view.dart';

/// Análisis de imagen con IA de una mascota: tomar o elegir la foto, ver los
/// hallazgos y los análisis anteriores.
///
/// El dueño solo analiza fotos de piel; el veterinario también radiografías y,
/// si viene desde una consulta en curso, la asocia a ella.
class VisionAnalysesView extends StatefulWidget {
  const VisionAnalysesView({
    super.key,
    required this.petId,
    this.imageTypes = const [VisionImageType.skin],
    this.consultationId,
  });

  final int petId;
  final List<VisionImageType> imageTypes;
  final int? consultationId;

  @override
  State<VisionAnalysesView> createState() => _VisionAnalysesViewState();
}

class _VisionAnalysesViewState extends State<VisionAnalysesView> {
  late VisionImageType _type = widget.imageTypes.first;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final accountId = context.read<IamStore>().session?.accountId;
    final credits = context.read<SubscriptionStore>();
    await context.read<VisionAnalysisStore>().load(widget.petId);
    if (accountId != null) await credits.loadCredits(accountId);
  }

  Future<void> _analyze(ImageSourceOption source) async {
    final picker = context.read<ImagePickerService>();
    final store = context.read<VisionAnalysisStore>();
    final credits = context.read<SubscriptionStore>();
    final accountId = context.read<IamStore>().session?.accountId;
    final messenger = ScaffoldMessenger.of(context);
    void show(String message) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

    final image = await picker.pick(source);
    if (image == null || !mounted) return;
    try {
      await store.analyze(
        petId: widget.petId,
        imageType: _type,
        image: image,
        consultationId: widget.consultationId,
      );
      show('Análisis listo');
    } on ArgumentError {
      show('Solo se aceptan fotos JPG, PNG o WEBP de hasta 10 MB.');
    } on ApiError catch (error) {
      show(aiErrorMessage(error));
      // Si el modelo falló, el backend guarda el análisis como FAILED: se muestra.
      await store.load(widget.petId);
    }
    if (accountId != null) await credits.loadCredits(accountId);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<VisionAnalysisStore>();
    final vision = context.watch<SubscriptionStore>().credits?.computerVision;
    final analyses = store.analysesOf(widget.petId);
    final error = store.errorOf(widget.petId);
    final text = Theme.of(context).textTheme;
    final noCredits = vision != null && vision.isExhausted;

    String? creditsLabel;
    if (vision != null) {
      creditsLabel = vision.limit == 0
          ? 'Tu plan no incluye análisis de imágenes'
          : noCredits
              ? 'Ya usaste los análisis de este mes'
              : 'Te quedan ${vision.available} de ${vision.limit} análisis este mes';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Análisis de imagen con IA')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.center_focus_strong_outlined, color: AppColors.turquoise),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.consultationId == null
                              ? 'Analizar una foto'
                              : 'Analizar para la consulta N.° ${widget.consultationId}',
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Análisis orientativo: señala posibles hallazgos para conversar con el '
                    'veterinario. No es un diagnóstico.',
                    key: const Key('vision.disclaimer'),
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                  if (widget.imageTypes.length > 1) ...[
                    const SizedBox(height: 12),
                    SegmentedButton<VisionImageType>(
                      segments: [
                        for (final type in widget.imageTypes)
                          ButtonSegment(
                            value: type,
                            label: Text(type.label, key: Key('vision.type.${type.code}')),
                          ),
                      ],
                      selected: {_type},
                      onSelectionChanged: store.isAnalyzing
                          ? null
                          : (selection) => setState(() => _type = selection.first),
                    ),
                  ] else ...[
                    const SizedBox(height: 4),
                    Text(
                      'Toma la foto de cerca, con buena luz y la lesión enfocada.',
                      style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                  if (creditsLabel != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      creditsLabel,
                      key: const Key('vision.credits'),
                      style: text.bodySmall?.copyWith(
                        color: noCredits ? AppColors.danger : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (store.isAnalyzing)
                    const Row(
                      key: Key('vision.analyzing'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 12),
                        Text('Analizando la imagen…'),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('vision.camera'),
                            onPressed: noCredits
                                ? null
                                : () => openVisionCamera(
                                      context,
                                      petId: widget.petId,
                                      imageTypes: widget.imageTypes,
                                      initialType: _type,
                                      consultationId: widget.consultationId,
                                    ),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: const Text('Tomar foto'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('vision.gallery'),
                            onPressed: noCredits ? null : () => _analyze(ImageSourceOption.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Galería'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (analyses == null && error != null)
              EmptyState(
                icon: Icons.wifi_off,
                title: 'No se pudieron cargar los análisis',
                message: aiErrorMessage(error),
                actionLabel: 'Reintentar',
                onAction: _refresh,
              )
            else if (analyses == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (analyses.isEmpty)
              const EmptyState(
                icon: Icons.image_search_outlined,
                title: 'Aún no hay análisis',
                message: 'Los resultados aparecen aquí y quedan en la historia de la mascota.',
              )
            else
              for (final analysis in analyses) ...[
                VisionAnalysisCard(key: ValueKey(analysis.id), analysis: analysis),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}
