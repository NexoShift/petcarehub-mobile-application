import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/status_chip.dart';
import '../../domain/model/plan.dart';

/// Tarjeta de un plan con su precio, beneficios y botón de pago.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.plan,
    this.isCurrent = false,
    this.actionLabel,
    this.onChoose,
    this.loading = false,
  });

  final Plan plan;
  final bool isCurrent;

  /// null oculta el botón (el plan vigente no se puede volver a pagar).
  final String? actionLabel;
  final VoidCallback? onChoose;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: plan.isPremium ? AppColors.turquoiseSoft : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(plan.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (isCurrent)
                const StatusChip(label: 'Tu plan', color: AppColors.success, icon: Icons.check)
              else if (plan.isPremium)
                const StatusChip(label: 'Recomendado', color: AppColors.navy, icon: Icons.star),
            ],
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: plan.priceLabel,
                  style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.navy),
                ),
                TextSpan(text: ' / mes', style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final feature in plan.features)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, size: 18, color: AppColors.turquoise),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature)),
                ],
              ),
            ),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            FilledButton(
              key: Key('plans.choose.${plan.code}'),
              onPressed: loading ? null : onChoose,
              child: loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.navy),
                    )
                  : Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
