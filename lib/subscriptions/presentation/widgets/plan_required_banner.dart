import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../iam/application/iam_store.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../application/subscription_store.dart';
import '../../domain/model/subscriber_type.dart';

/// Aviso en el inicio cuando la cuenta no tiene un plan activo.
///
/// Carga el plan la primera vez que se muestra. No aparece para el vet
/// agregado por la clínica, porque el plan lo gestiona el titular.
class PlanRequiredBanner extends StatefulWidget {
  const PlanRequiredBanner({super.key, required this.message});

  /// Qué se desbloquea con el plan ("registrar mascotas", "agregar veterinarios").
  final String message;

  @override
  State<PlanRequiredBanner> createState() => _PlanRequiredBannerState();
}

class _PlanRequiredBannerState extends State<PlanRequiredBanner> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = context.read<IamStore>().session;
      if (session == null || session.isClinicMember) return;
      context.read<SubscriptionStore>().load(
            accountId: session.accountId,
            subscriberType: SubscriberType.of(session.accountType),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<IamStore>().session;
    final store = context.watch<SubscriptionStore>();
    if (session == null || session.isClinicMember || !store.isLoaded || store.hasActivePlan) {
      return const SizedBox.shrink();
    }
    final pending = store.subscription?.isPending ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        key: const Key('plan.banner'),
        color: AppColors.turquoiseSoft,
        onTap: () => context.push(AppRoutes.plans),
        child: Row(
          children: [
            const Icon(Icons.workspace_premium, color: AppColors.navy, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pending ? 'Completa el pago de tu plan' : 'Activa tu plan',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
                  const SizedBox(height: 2),
                  Text(widget.message, style: const TextStyle(color: AppColors.textMuted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.navy),
          ],
        ),
      ),
    );
  }
}
