import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../clinical_attention/application/consultations_store.dart';
import '../../../clinical_attention/domain/model/aggregates/clinical_consultation.dart';
import '../../../clinical_attention/domain/model/value_objects/consultation_status.dart';
import '../../../profiles/application/clinic_patients_store.dart';
import '../../../profiles/application/pets_store.dart' show LoadStatus;
import '../../../profiles/application/profiles_store.dart';
import '../../../profiles/domain/model/pet.dart';
import '../../../profiles/presentation/widgets/register_patient_sheet.dart';
import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../../shared/presentation/widgets/profile_avatar.dart';
import '../../../shared/presentation/widgets/section_header.dart';
import '../../../subscriptions/presentation/widgets/plan_required_banner.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/patient_card.dart';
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
    final patients = context.read<ClinicPatientsStore>();
    final consultations = context.read<ConsultationsStore>();
    await patients.load(clinicId, force: force);
    await consultations.loadForPets([for (final p in patients.allPatients) p.id], force: force);
    if (mounted) setState(() => _updatedAt = DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfilesStore>();
    final patients = context.watch<ClinicPatientsStore>();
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
    } else if (patients.status == LoadStatus.error) {
      body = EmptyState(
        icon: Icons.wifi_off,
        title: 'No se pudieron cargar los pacientes',
        message: patients.error,
        actionLabel: 'Reintentar',
        onAction: () => _load(force: true),
      );
    } else if (patients.status != LoadStatus.loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final today = DateUtils.dateOnly(DateTime.now());
      final ofClinic = store.ofClinic(clinicId);
      final waiting = ofClinic.where((c) => c.status == ConsultationStatus.created).toList();
      final inProgress = ofClinic.where((c) => c.isInProgress).toList();
      // Una tarjeta por paciente: la consulta en curso primero; luego la sala de espera
      // (la que llegó antes, primero).
      final byId = {for (final p in patients.allPatients) p.id: p};
      List<Pet> petsOf(Iterable<ClinicalConsultation> list) =>
          {for (final c in list) ?byId[c.petId]}.toList();
      final inProgressPets = petsOf(inProgress);
      final waitingPets = petsOf(waiting.reversed).where((p) => !inProgressPets.contains(p)).toList();
      final attendedToday = ofClinic
          .where((c) =>
              c.status == ConsultationStatus.completed &&
              c.completedAt != null &&
              DateUtils.dateOnly(c.completedAt!.toLocal()) == today)
          .length;
      final loadingConsultations = patients.allPatients.any((p) => store.isLoading(p.id));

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
                    : '${Formatters.count(patients.allPatients.length, 'paciente registrado', 'pacientes registrados')}'
                        '${_updatedAt == null ? '' : ' · Actualizado ${Formatters.time(_updatedAt!)}'}',
                style: text.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 16),
            if (inProgressPets.isNotEmpty) ...[
              const SectionHeader(title: 'En curso'),
              const SizedBox(height: 8),
              for (final pet in inProgressPets) _card(pet, clinicId),
            ],
            if (waitingPets.isNotEmpty) ...[
              const SectionHeader(title: 'En sala de espera'),
              const SizedBox(height: 8),
              for (final pet in waitingPets) _card(pet, clinicId),
            ],
            if (inProgressPets.isEmpty && waitingPets.isEmpty && !loadingConsultations)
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

  Widget _card(Pet pet, int clinicId) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: PatientCard(key: ValueKey('agenda.${pet.id}'), pet: pet, clinicId: clinicId),
      );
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
