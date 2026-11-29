import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/status_chip.dart';
import '../../domain/model/plan.dart';
import '../../domain/model/subscription.dart';
import '../../domain/model/subscription_status.dart';

/// Estado del plan de la cuenta: qué tiene, hasta cuándo y qué puede hacer.
class SubscriptionStatusCard extends StatelessWidget {
  const SubscriptionStatusCard({
    super.key,
    required this.subscription,
    required this.plan,
    required this.isActive,
    required this.onVerifyPayment,
    required this.onToggleRenewal,
    this.updatingRenewal = false,
  });

  final Subscription? subscription;
  final Plan? plan;

  /// Activa y dentro del periodo pagado.
  final bool isActive;
  final VoidCallback onVerifyPayment;
  final VoidCallback onToggleRenewal;
  final bool updatingRenewal;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final subscription = this.subscription;
    final (Color color, String title, String message) = switch (subscription?.status) {
      null => (
          AppColors.warning,
          'Aún no tienes un plan',
          'Elige un plan para registrar mascotas y usar el asistente IA.',
        ),
      SubscriptionStatus.pending => (
          AppColors.warning,
          'Falta completar el pago',
          'Completa el pago en Stripe. Si ya pagaste, toca "Verificar pago".',
        ),
      SubscriptionStatus.active when isActive => (
          AppColors.success,
          plan?.name ?? 'Plan activo',
          subscription!.cancelAtPeriodEnd
              ? 'No se renovará. Tienes acceso hasta el ${_end(subscription)}.'
              : 'Se renueva el ${_end(subscription)}.',
        ),
      SubscriptionStatus.active => (
          AppColors.warning,
          'Actualizando tu plan',
          'Stripe está confirmando la renovación. Vuelve a verificar en unos minutos.',
        ),
      SubscriptionStatus.pastDue => (
          AppColors.danger,
          'Pago atrasado',
          'Stripe no pudo cobrar la renovación y lo volverá a intentar. Revisa tu tarjeta.',
        ),
      SubscriptionStatus.canceled || SubscriptionStatus.expired => (
          AppColors.danger,
          'Tu plan terminó',
          'Elige un plan para seguir registrando mascotas y usando la IA.',
        ),
    };
    final status = subscription?.status;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  key: const Key('plans.status.title'),
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (status != null) StatusChip(label: status.label, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(message, style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
          if (status == SubscriptionStatus.pending ||
              (status == SubscriptionStatus.active && !isActive)) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('plans.verify'),
              onPressed: onVerifyPayment,
              icon: const Icon(Icons.refresh),
              label: const Text('Verificar pago'),
            ),
          ],
          if (isActive) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('plans.renewal'),
              onPressed: updatingRenewal ? null : onToggleRenewal,
              style: subscription!.cancelAtPeriodEnd
                  ? null
                  : OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              child: Text(subscription.cancelAtPeriodEnd ? 'Reanudar renovación' : 'Cancelar renovación'),
            ),
          ],
        ],
      ),
    );
  }

  static String _end(Subscription subscription) =>
      subscription.currentPeriodEnd == null ? '-' : Formatters.date(subscription.currentPeriodEnd!);
}
