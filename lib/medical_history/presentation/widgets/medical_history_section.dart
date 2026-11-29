import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/section_header.dart';
import '../../../shared/presentation/widgets/status_chip.dart';
import '../../application/medical_history_store.dart';
import '../medical_history_error_messages.dart';
import 'allergy_tile.dart';

/// Resumen de la historia médica en la ficha de la mascota.
class MedicalHistorySection extends StatefulWidget {
  const MedicalHistorySection({super.key, required this.petId, required this.onOpen});

  final int petId;
  final VoidCallback onOpen;

  @override
  State<MedicalHistorySection> createState() => _MedicalHistorySectionState();
}

class _MedicalHistorySectionState extends State<MedicalHistorySection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MedicalHistoryStore>().load(widget.petId, force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MedicalHistoryStore>();
    final history = store.historyOf(widget.petId);
    final error = store.errorOf(widget.petId);
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.textMuted);

    Widget body;
    if (history == null && error != null) {
      body = Text(medicalHistoryErrorMessage(error), style: muted);
    } else if (history == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final booster = history.nextBooster;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (history.allergies.isEmpty)
            Text('Sin alergias registradas.', style: muted)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in history.allergiesBySeverity)
                  StatusChip(label: a.allergen, color: allergyColor(a.severity), icon: Icons.warning_amber),
              ],
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.vaccines_outlined, size: 18, color: AppColors.navy),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  history.vaccinations.isEmpty
                      ? 'Sin vacunas registradas'
                      : '${history.vaccinations.length} vacuna${history.vaccinations.length == 1 ? '' : 's'}'
                          '${booster == null ? '' : ' · próximo refuerzo ${Formatters.date(booster.nextDoseOn!)}'}',
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'Historial médico', actionLabel: 'Ver todo', onAction: widget.onOpen),
        const SizedBox(height: 8),
        AppCard(key: const Key('medicalHistory.section'), onTap: widget.onOpen, child: body),
      ],
    );
  }
}
