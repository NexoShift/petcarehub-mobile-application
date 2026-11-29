import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../application/vision_analysis_store.dart';
import '../../domain/model/vision_analysis.dart';
import 'findings_image.dart';

/// Un análisis: la imagen con sus cajas y los hallazgos con su porcentaje.
class VisionAnalysisCard extends StatefulWidget {
  const VisionAnalysisCard({super.key, required this.analysis});

  final VisionAnalysis analysis;

  @override
  State<VisionAnalysisCard> createState() => _VisionAnalysisCardState();
}

class _VisionAnalysisCardState extends State<VisionAnalysisCard> {
  late final Future<Uint8List> _image =
      context.read<VisionAnalysisStore>().imageOf(widget.analysis.id);

  @override
  Widget build(BuildContext context) {
    final analysis = widget.analysis;
    final text = Theme.of(context).textTheme;
    final ranked = analysis.rankedFindings;
    final located = [for (final f in ranked) if (f.hasLocation) f];

    return AppCard(
      key: Key('vision.analysis.${analysis.id}'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${analysis.imageType.label} · ${Formatters.dateTime(analysis.createdAt.toLocal())}',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
              ),
              if (analysis.consultationId != null)
                Text('Consulta N.° ${analysis.consultationId}', style: text.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FutureBuilder<Uint8List>(
              future: _image,
              builder: (context, snapshot) => switch (snapshot) {
                AsyncSnapshot(:final data?) when data.isNotEmpty =>
                  FindingsImage(bytes: data, findings: located),
                AsyncSnapshot(hasError: true) => const AspectRatio(
                    aspectRatio: 4 / 3,
                    child: ColoredBox(
                      color: AppColors.background,
                      child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted),
                    ),
                  ),
                _ => const AspectRatio(
                    aspectRatio: 4 / 3,
                    child: ColoredBox(
                      color: AppColors.background,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
              },
            ),
          ),
          const SizedBox(height: 12),
          if (analysis.isFailed)
            Text(
              'No se pudo analizar esta imagen. No se descontó el crédito; intenta con otra foto.',
              style: text.bodyMedium?.copyWith(color: AppColors.danger),
            )
          else if (ranked.isEmpty)
            Text(
              'El modelo no encontró hallazgos con suficiente confianza.',
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            )
          else
            for (final finding in ranked)
              VisionFindingRow(
                finding: finding,
                color: finding.hasLocation ? findingColor(located.indexOf(finding)) : AppColors.navy,
              ),
        ],
      ),
    );
  }
}

/// Un hallazgo con su porcentaje y una barra del color de su caja.
class VisionFindingRow extends StatelessWidget {
  const VisionFindingRow({super.key, required this.finding, required this.color});

  final VisionFinding finding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      key: Key('vision.finding.${finding.id}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  finding.displayLabel,
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (finding.probable)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text('Probable', style: text.labelSmall?.copyWith(color: AppColors.warning)),
                ),
              Text('${finding.confidencePercentage} %', style: text.bodyMedium),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: finding.confidencePercentage / 100,
              minHeight: 6,
              color: color,
              backgroundColor: AppColors.border,
            ),
          ),
        ],
      ),
    );
  }
}
