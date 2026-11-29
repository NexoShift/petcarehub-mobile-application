import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../clinical_attention/application/consultations_store.dart';
import '../../../clinical_attention/application/patient_directory_store.dart';
import '../../../clinical_attention/domain/model/aggregates/clinical_consultation.dart';
import '../../../clinical_attention/domain/model/value_objects/consultation_status.dart';
import '../../../profiles/application/profiles_store.dart';
import '../../../profiles/presentation/widgets/register_patient_sheet.dart';
import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../../shared/presentation/widgets/profile_avatar.dart';
import '../../../shared/presentation/widgets/section_header.dart';
import '../../../subscriptions/presentation/widgets/plan_required_banner.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/quick_action_card.dart';
import 'home_shell.dart';

/// Inicio del veterinario: las consultas de hoy de su clínica (en sala de
/// espera, en curso y atendidas) y accesos rápidos.
///
/// La API lista las consultas por mascota, así que se piden las de cada
/// paciente de la clínica (de a pocas) y se filtran por clínica.
class VetHomeView extends StatefulWidget {
  const VetHomeView({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<VetHomeView> createState() => _VetHomeViewState();
}

class _VetHomeViewState extends State<VetHomeView> {
  DateTime? _updatedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    final clinicId = context.read<ProfilesStore>().clinicId;
    if (clinicId == null) return;
    final directory = context.read<PatientDirectoryStore>();
    final consultations = context.read<ConsultationsStore>();
    await directory.loadClinic(clinicId, force: force);
    final patients = directory.patients ?? const [];
    await consultations.loadForPets([for (final p in patients) p.petId], force: force);
    if (mounted) setState(() => _updatedAt = DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfilesStore>();
    final directory = context.watch<PatientDirectoryStore>();
    final store = context.watch<ConsultationsStore>();
    final vet = profiles.veterinarian;
    final clinicId = profiles.clinicId;
    final text = Theme.of(context).textTheme;

    final header = Container(
      color: AppColors.navy,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: DashboardHeader(
        dark: true,
        role: profiles.clinic?.name ?? 'Médico veterinario',
        greeting: vet == null ? 'Hoy en la clínica' : 'Dr(a). ${vet.firstName}',
        imageUrl: vet?.profileImageUrl,
        initials: vet == null ? null : ProfileAvatar.initialsOf(vet.firstName, vet.lastName),
        onAvatarTap: widget.onOpenProfile,
      ),
    );

    Widget body;
    if (clinicId == null) {
      body = const EmptyState(
        icon: Icons.badge_outlined,
        title: 'Tu perfil aún no está listo',
        message: 'El administrador de tu clínica debe registrar tu perfil de veterinario desde la web.',
      );
    } else if (directory.error != null && directory.patients == null) {
      body = EmptyState(
        icon: Icons.wifi_off,
        title: 'No se pudieron cargar los pacientes',
        actionLabel: 'Reintentar',
        onAction: () => _load(force: true),
      );
    } else if (directory.patients == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final today = DateUtils.dateOnly(DateTime.now());
      final ofClinic = store.ofClinic(clinicId);
      final waiting = ofClinic.where((c) => c.status == ConsultationStatus.created).toList();
      final inProgress = ofClinic.where((c) => c.isInProgress).toList();
      final attendedToday = ofClinic
          .where((c) =>
              c.status == ConsultationStatus.completed &&
              c.completedAt != null &&
              DateUtils.dateOnly(c.completedAt!.toLocal()) == today)
          .length;
      final loadingConsultations = directory.patients!.any((p) => store.isLoading(p.petId));

      body = RefreshIndicator(
        onRefresh: () => _load(force: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            const PlanRequiredBanner(
              message: 'Con el plan de la clínica agregas veterinarios y usas la IA en consulta.',
            ),
            Row(
              children: [
                _Stat(key: const Key('vetHome.waiting'), label: 'En sala', value: waiting.length),
                _Stat(key: const Key('vetHome.inProgress'), label: 'En curso', value: inProgress.length),
                _Stat(key: const Key('vetHome.attended'), label: 'Atendidas hoy', value: attendedToday),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                loadingConsultations
                    ? 'Actualizando consultas…'
                    : '${directory.patients!.length} pacientes registrados'
                        '${_updatedAt == null ? '' : ' · Actualizado ${Formatters.time(_updatedAt!)}'}',
                style: text.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 16),
            if (inProgress.isNotEmpty) ...[
              const SectionHeader(title: 'En curso'),
              const SizedBox(height: 8),
              for (final c in inProgress) _AgendaTile(consultation: c),
              const SizedBox(height: 8),
            ],
            if (waiting.isNotEmpty) ...[
              const SectionHeader(title: 'En sala de espera'),
              const SizedBox(height: 8),
              for (final c in waiting) _AgendaTile(consultation: c),
              const SizedBox(height: 8),
            ],
            if (inProgress.isEmpty && waiting.isEmpty && !loadingConsultations)
              AppCard(
                child: Text(
                  'No hay consultas abiertas. Las que registres aparecen aquí.',
                  key: const Key('vetHome.empty'),
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
              ),
            const SizedBox(height: 16),
            const SectionHeader(title: 'Acciones rápidas'),
            const SizedBox(height: 8),
            _QuickActions(clinicId: clinicId),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: Column(children: [header, Expanded(child: body)])),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.navy),
            ),
            Text(label, style: text.labelSmall?.copyWith(color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Una consulta abierta: paciente, motivo, desde cuándo y el botón para seguir.
class _AgendaTile extends StatelessWidget {
  const _AgendaTile({required this.consultation});

  final ClinicalConsultation consultation;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final patient = context.watch<PatientDirectoryStore>().patientOf(consultation.petId);
    final since = consultation.startedAt ?? consultation.createdAt;
    final inProgress = consultation.isInProgress;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        key: Key('vetHome.consultation.${consultation.id}'),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ProfileAvatar(
                  radius: 24,
                  imageUrl: patient?.photoUrl,
                  fallbackIcon: Icons.pets,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient?.name ?? 'Paciente',
                        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                      ),
                      if (patient != null)
                        Text(
                          patient.speciesAndBreed,
                          style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                        ),
                    ],
                  ),
                ),
                Text(
                  '${inProgress ? 'Desde' : 'Llegó'} ${Formatters.time(since.toLocal())}',
                  style: text.labelSmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Motivo: ', style: TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: consultation.reason),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: AppColors.text),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: Key('vetHome.open.${consultation.id}'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: () => context.push(AppRoutes.consultation(consultation.id)),
              icon: Icon(inProgress ? Icons.play_circle_outline : Icons.play_arrow),
              label: Text(inProgress ? 'Continuar consulta' : 'Iniciar consulta'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.clinicId});

  final int clinicId;

  @override
  Widget build(BuildContext context) {
    final shell = StatefulNavigationShell.maybeOf(context);
    final actions = [
      QuickActionCard(
        icon: Icons.person_add_alt_1_outlined,
        title: 'Registrar paciente',
        subtitle: 'Con el ID del tutor',
        onTap: () => showRegisterPatientSheet(context, clinicId: clinicId),
      ),
      QuickActionCard(
        icon: Icons.post_add_outlined,
        title: 'Nueva consulta',
        subtitle: 'Abrir una atención',
        onTap: () => context.push(AppRoutes.newConsultation()),
      ),
      QuickActionCard(
        icon: Icons.groups_outlined,
        title: 'Pacientes',
        subtitle: 'Directorio de la clínica',
        onTap: shell == null ? null : () => shell.goBranch(HomeShell.patientsBranch),
      ),
      QuickActionCard(
        icon: Icons.center_focus_strong_outlined,
        title: 'Análisis IA',
        subtitle: 'Piel y radiografía',
        highlighted: true,
        onTap: shell == null ? null : () => shell.goBranch(HomeShell.visionBranch),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final a in actions) SizedBox(width: width, child: a)],
        );
      },
    );
  }
}
