import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/status_chip.dart';
import '../../domain/model/allergy.dart';
import '../../domain/model/vaccination.dart';

Color allergyColor(AllergySeverity severity) => switch (severity) {
  AllergySeverity.mild => AppColors.success,
  AllergySeverity.moderate => AppColors.warning,
  AllergySeverity.severe => AppColors.danger,
};

class AllergyTile extends StatelessWidget {
  const AllergyTile({super.key, required this.allergy});

  final Allergy allergy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  allergy.allergen,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
              ),
              StatusChip(label: allergy.severity.label, color: allergyColor(allergy.severity)),
            ],
          ),
          if (allergy.reaction != null) ...[const SizedBox(height: 4), Text(allergy.reaction!)],
          if (allergy.notes != null) ...[const SizedBox(height: 4), Text(allergy.notes!, style: muted)],
          const SizedBox(height: 4),
          Text('${allergy.reportedBy.label} · ${Formatters.date(allergy.recordedAt)}', style: muted),
        ],
      ),
    );
  }
}

class VaccinationTile extends StatelessWidget {
  const VaccinationTile({super.key, required this.vaccination, required this.today});

  final Vaccination vaccination;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    final v = vaccination;
    return AppCard(
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.turquoiseSoft,
            child: Icon(Icons.vaccines_outlined, color: AppColors.navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.doseNumber == null ? v.vaccineName : '${v.vaccineName} · dosis ${v.doseNumber}',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
                Text('Aplicada el ${Formatters.date(v.appliedOn)}', style: muted),
                if (v.batchNumber != null) Text('Lote ${v.batchNumber}', style: muted),
                if (v.nextDoseOn != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: StatusChip(
                      label: v.isBoosterDueAt(today)
                          ? 'Refuerzo vencido (${Formatters.date(v.nextDoseOn!)})'
                          : 'Refuerzo el ${Formatters.date(v.nextDoseOn!)}',
                      color: v.isBoosterDueAt(today) ? AppColors.danger : AppColors.deepBlue,
                      icon: Icons.event_repeat,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
