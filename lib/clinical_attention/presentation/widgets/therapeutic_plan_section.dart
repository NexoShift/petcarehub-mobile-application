import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/status_chip.dart';
import '../../domain/model/entities/prescription.dart';
import '../../domain/model/entities/treatment.dart';
import '../../domain/model/value_objects/treatment_status.dart';
import 'clinical_action_button.dart';
import 'clinical_card.dart';

/// Plan terapéutico: tratamientos y recetas. Sin callbacks es de solo lectura
/// (registro cerrado o vista del dueño).
class TherapeuticPlanSection extends StatelessWidget {
  const TherapeuticPlanSection({
    super.key,
    required this.treatments,
    required this.prescriptions,
    this.onAddTreatment,
    this.onAddPrescription,
  });

  final List<Treatment> treatments;
  final List<Prescription> prescriptions;
  final VoidCallback? onAddTreatment;
  final VoidCallback? onAddPrescription;

  bool get _editable => onAddTreatment != null || onAddPrescription != null;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClinicalCard(
          icon: Icons.healing_outlined,
          title: 'Tratamientos',
          subtitle: 'Indicaciones para el tutor',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (treatments.isEmpty)
                Text('Aún no hay tratamientos.', style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
              for (final t in treatments)
                _Item(
                  title: t.description,
                  trailing: StatusChip(label: t.status.label, color: _statusColor(t.status)),
                  lines: [
                    t.instruction,
                    t.endDate == null
                        ? 'Desde el ${Formatters.date(t.startDate)}'
                        : 'Del ${Formatters.date(t.startDate)} al ${Formatters.date(t.endDate!)}',
                  ],
                  mutedFrom: 1,
                  mutedStyle: muted,
                ),
              if (onAddTreatment != null) ...[
                const SizedBox(height: 8),
                ClinicalActionButton(
                  key: const Key('treatments.add'),
                  label: 'Agregar tratamiento',
                  onPressed: onAddTreatment,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        ClinicalCard(
          icon: Icons.receipt_long_outlined,
          title: 'Recetas',
          subtitle: _editable ? 'Una receta no se modifica después de emitirla' : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (prescriptions.isEmpty)
                Text('Aún no hay recetas.', style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
              for (final p in prescriptions)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Receta del ${Formatters.dateTime(p.issuedAt)}', style: muted),
                      const SizedBox(height: 6),
                      for (final m in p.medications)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(Icons.medication_outlined, size: 18, color: AppColors.turquoise),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${m.name} · ${m.dosage}',
                                      style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    Text('${m.frequency} durante ${m.duration}', style: text.bodyMedium),
                                    if (m.indication != null) Text(m.indication!, style: muted),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (p.generalInstruction != null) ...[
                        const Divider(height: 16),
                        Text(p.generalInstruction!, style: text.bodyMedium),
                      ],
                    ],
                  ),
                ),
              if (onAddPrescription != null) ...[
                const SizedBox(height: 8),
                ClinicalActionButton(
                  key: const Key('prescriptions.add'),
                  label: 'Emitir receta',
                  onPressed: onAddPrescription,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static Color _statusColor(TreatmentStatus status) => switch (status) {
    TreatmentStatus.active => AppColors.success,
    TreatmentStatus.completed => AppColors.textMuted,
    TreatmentStatus.suspended => AppColors.warning,
  };
}

class _Item extends StatelessWidget {
  const _Item({
    required this.title,
    required this.lines,
    this.trailing,
    this.mutedFrom = 99,
    this.mutedStyle,
  });

  final String title;
  final List<String> lines;
  final Widget? trailing;
  final int mutedFrom;
  final TextStyle? mutedStyle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 4),
          for (final (i, line) in lines.indexed)
            Text(line, style: i >= mutedFrom ? mutedStyle : text.bodyMedium),
        ],
      ),
    );
  }
}
