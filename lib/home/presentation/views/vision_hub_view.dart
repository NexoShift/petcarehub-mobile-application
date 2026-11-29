import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../clinical_attention/application/patient_directory_store.dart';
import '../../../iam/application/iam_store.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../../shared/presentation/widgets/profile_avatar.dart';
import '../../../subscriptions/application/subscription_store.dart';

/// Pestaña "Análisis IA" del veterinario: elige el paciente y abre la cámara
/// para analizar piel o radiografía. Desde una consulta en curso se usa el
/// botón de la consulta, que deja el análisis asociado a ella.
class VisionHubView extends StatefulWidget {
  const VisionHubView({
    super.key,
    required this.clinicId,
    required this.onOpen,
    this.actions = const [],
  });

  final int? clinicId;
  final ValueChanged<int> onOpen;
  final List<Widget> actions;

  @override
  State<VisionHubView> createState() => _VisionHubViewState();
}

class _VisionHubViewState extends State<VisionHubView> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    final clinicId = widget.clinicId;
    final accountId = context.read<IamStore>().session?.accountId;
    final credits = context.read<SubscriptionStore>();
    if (clinicId != null) {
      await context.read<PatientDirectoryStore>().loadClinic(clinicId, force: force);
    }
    if (accountId != null) await credits.loadCredits(accountId);
  }

  @override
  Widget build(BuildContext context) {
    final directory = context.watch<PatientDirectoryStore>();
    final vision = context.watch<SubscriptionStore>().credits?.computerVision;
    final text = Theme.of(context).textTheme;

    Widget list;
    if (widget.clinicId == null) {
      list = const EmptyState(
        icon: Icons.badge_outlined,
        title: 'Tu perfil aún no está listo',
        message: 'El administrador de tu clínica debe registrar tu perfil de veterinario desde la web.',
      );
    } else if (directory.patients == null && directory.error != null) {
      list = EmptyState(
        icon: Icons.wifi_off,
        title: 'No se pudieron cargar los pacientes',
        actionLabel: 'Reintentar',
        onAction: () => _load(force: true),
      );
    } else if (directory.patients == null) {
      list = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      final patients = directory.search(_query);
      list = Column(
        children: [
          if (patients.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                directory.patients!.isEmpty
                    ? 'Aún no tienes pacientes registrados.'
                    : 'Ningún paciente coincide con la búsqueda.',
                style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
              ),
            ),
          for (final p in patients)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                key: Key('visionHub.patient.${p.petId}'),
                onTap: () => widget.onOpen(p.petId),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ProfileAvatar(radius: 22, imageUrl: p.photoUrl, fallbackIcon: Icons.pets),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                          ),
                          Text(
                            '${p.speciesAndBreed} · ${p.code}',
                            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.photo_camera_outlined, color: AppColors.turquoise),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Análisis visual IA', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [...widget.actions, const SizedBox(width: 8)],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(force: true),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              color: AppColors.turquoiseSoft,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.center_focus_strong, color: AppColors.navy),
                      const SizedBox(width: 8),
                      Text(
                        'Piel y radiografía',
                        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Elige al paciente y toma la foto con la cámara. El resultado es orientativo '
                    'y queda en su historia.',
                    style: text.bodySmall?.copyWith(color: AppColors.text),
                  ),
                  if (vision != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      vision.limit == 0
                          ? 'El plan de la clínica no incluye análisis de imágenes'
                          : 'Quedan ${vision.available} de ${vision.limit} análisis este mes',
                      key: const Key('visionHub.credits'),
                      style: text.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: vision.isExhausted ? AppColors.danger : AppColors.navy,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (directory.patients?.isNotEmpty ?? false) ...[
              TextField(
                key: const Key('visionHub.search'),
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'Buscar paciente, raza o ID',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
            ],
            list,
          ],
        ),
      ),
    );
  }
}
