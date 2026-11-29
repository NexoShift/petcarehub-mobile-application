import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../iam/application/iam_store.dart';
import '../../../shared/domain/api_error.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../../shared/presentation/widgets/section_header.dart';
import '../../application/subscription_store.dart';
import '../../domain/model/plan.dart';
import '../../domain/model/subscriber_type.dart';
import '../subscription_error_messages.dart';
import '../widgets/plan_card.dart';
import '../widgets/subscription_status_card.dart';

/// "Mi plan": elegir plan, pagarlo en Stripe Checkout y gestionar la renovación.
///
/// Solo el dueño de mascota y el admin de la clínica (la API lo exige).
class PlansView extends StatefulWidget {
  const PlansView({super.key, this.actions = const []});

  /// Arriba a la derecha (el avatar que abre el perfil cuando es una pestaña).
  final List<Widget> actions;

  @override
  State<PlansView> createState() => _PlansViewState();
}

class _PlansViewState extends State<PlansView> with WidgetsBindingObserver {
  /// Se abrió Stripe: al volver a la app hay que leer el nuevo estado.
  bool _waitingCheckout = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingCheckout) _verify();
  }

  int? get _accountId => context.read<IamStore>().session?.accountId;

  Future<void> _load({bool force = false}) async {
    final session = context.read<IamStore>().session;
    if (session == null) return;
    await context.read<SubscriptionStore>().load(
          accountId: session.accountId,
          subscriberType: SubscriberType.of(session.accountType),
          force: force,
        );
  }

  Future<void> _verify() async {
    final accountId = _accountId;
    if (accountId == null) return;
    final store = context.read<SubscriptionStore>();
    final wasActive = store.hasActivePlan;
    await store.refresh(accountId);
    if (!mounted) return;
    if (store.hasActivePlan) {
      _waitingCheckout = false;
      if (!wasActive) _snack('¡Listo! Tu plan está activo.');
    } else {
      _snack('Aún no recibimos la confirmación de Stripe. Si ya pagaste, espera un momento.');
    }
  }

  Future<void> _choose(Plan plan) async {
    final accountId = _accountId;
    if (accountId == null) return;
    try {
      await context.read<SubscriptionStore>().choosePlan(accountId: accountId, plan: plan);
      _waitingCheckout = true;
    } on ApiError catch (error) {
      if (mounted) _snack(subscriptionErrorMessage(error));
    }
  }

  Future<void> _toggleRenewal() async {
    final accountId = _accountId;
    final store = context.read<SubscriptionStore>();
    final cancel = !(store.subscription?.cancelAtPeriodEnd ?? false);
    if (cancel) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Cancelar la renovación?'),
          content: const Text(
            'Tu plan seguirá activo hasta el final del periodo pagado y luego no se cobrará más.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Volver')),
            TextButton(
              key: const Key('plans.renewal.confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cancelar renovación', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    if (accountId == null) return;
    try {
      await store.setCancelAtPeriodEnd(accountId: accountId, cancel: cancel);
      if (mounted) _snack(cancel ? 'Renovación cancelada.' : 'Renovación reanudada.');
    } on ApiError catch (error) {
      if (mounted) _snack(subscriptionErrorMessage(error));
    }
  }

  void _snack(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SubscriptionStore>();
    final subscription = store.subscription;

    Widget body;
    if (store.status == SubscriptionLoadStatus.error) {
      body = EmptyState(
        icon: Icons.wifi_off,
        title: 'No se pudieron cargar los planes',
        message: store.error,
        actionLabel: 'Reintentar',
        onAction: () => _load(force: true),
      );
    } else if (!store.isLoaded) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final text = Theme.of(context).textTheme;
      body = RefreshIndicator(
        onRefresh: () => _load(force: true),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SubscriptionStatusCard(
              subscription: subscription,
              plan: store.currentPlan,
              isActive: store.hasActivePlan,
              updatingRenewal: store.updatingRenewal,
              onVerifyPayment: _verify,
              onToggleRenewal: _toggleRenewal,
            ),
            const SizedBox(height: 24),
            SectionHeader(title: store.canChoosePlan ? 'Elige tu plan' : 'Planes disponibles'),
            const SizedBox(height: 8),
            for (final plan in store.plans) ...[
              PlanCard(
                plan: plan,
                isCurrent: store.hasActivePlan && plan.id == subscription?.planId,
                actionLabel: !store.canChoosePlan
                    ? null
                    : subscription != null && subscription.isPending && subscription.planId == plan.id
                        ? 'Continuar pago'
                        : 'Elegir plan',
                loading: store.checkoutPlanId == plan.id,
                onChoose: store.checkoutPlanId == null ? () => _choose(plan) : null,
              ),
              const SizedBox(height: 12),
            ],
            Text(
              store.canChoosePlan
                  ? 'El pago se hace en la página segura de Stripe. Al terminar, vuelve a la app '
                      'y verás tu plan activo.'
                  : 'Para cambiar de plan, cancela la renovación y elige otro cuando termine el periodo.',
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mi plan', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [...widget.actions, const SizedBox(width: 8)],
      ),
      body: body,
    );
  }
}
