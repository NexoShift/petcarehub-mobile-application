import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/app_routes.dart';
import '../../../../clinical_attention/presentation/widgets/pet_consultations_section.dart';
import '../../../../clinical_exams/presentation/widgets/pet_clinical_exams_section.dart';
import '../../../../iam/application/iam_store.dart';
import '../../../../medical_history/presentation/widgets/medical_history_section.dart';
import '../../../../shared/domain/api_error.dart';
import '../../../../shared/presentation/formatters.dart';
import '../../../../shared/presentation/theme/app_colors.dart';
import '../../../../shared/presentation/widgets/app_card.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/info_tile.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/status_chip.dart';
import '../../../../subscriptions/presentation/subscription_error_messages.dart';
import '../../../application/pets_store.dart';
import '../../../application/profiles_store.dart';
import '../../../domain/model/clinic.dart';
import '../../../domain/model/pet.dart';
import '../../../domain/model/pet_sex.dart';
import '../../widgets/history_access_section.dart';
import '../../widgets/pet_code_chip.dart';
import '../../widgets/pet_photo.dart';

/// MM-05 Perfil de mascota y ficha biológica. La usan el dueño ([canEdit] true)
/// y el veterinario (solo lectura, desde la lista de pacientes).
class PetDetailView extends StatefulWidget {
  const PetDetailView({super.key, required this.petId, this.canEdit = false});

  final int petId;
  final bool canEdit;

  @override
  State<PetDetailView> createState() => _PetDetailViewState();
}

class _PetDetailViewState extends State<PetDetailView> {
  late Future<PetDetail> _detail;

  @override
  void initState() {
    super.initState();
    _detail = context.read<PetsStore>().fetchDetail(widget.petId);
  }

  void _reload() {
    // Cuerpo con llaves: setState no debe devolver el Future.
    setState(() {
      _detail = context.read<PetsStore>().fetchDetail(widget.petId);
    });
  }

  bool _changingStatus = false;

  Future<void> _archive(Pet pet) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Archivar a ${pet.name}?'),
        content: const Text(
          'Su historia clínica se conserva y deja de contar para tu plan. '
          'Mientras esté archivada no se podrá editar ni atender en una clínica.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Volver')),
          TextButton(
            key: const Key('pet.archive.confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _changeStatus(() => context.read<PetsStore>().archive(pet.id), '${pet.name} se archivó.');
  }

  Future<void> _restore(Pet pet) =>
      _changeStatus(() => context.read<PetsStore>().restore(pet.id), '${pet.name} está activa otra vez.');

  Future<void> _changeStatus(Future<Pet> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    setState(() => _changingStatus = true);
    try {
      await action();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(done)));
      _reload();
    } on ApiError catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(planRestrictionMessage(error) ?? error.message)),
      );
    } finally {
      if (mounted) setState(() => _changingStatus = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vetClinicId = widget.canEdit ? null : context.watch<ProfilesStore>().clinicId;
    final isVeterinarian = context.watch<IamStore>().session?.isVeterinarian ?? false;
    return FutureBuilder<PetDetail>(
      future: _detail,
      builder: (context, snapshot) {
        final detail = snapshot.data;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Perfil de mascota'),
            actions: [
              if (widget.canEdit && detail != null && !detail.pet.isArchived) ...[
                IconButton(
                  tooltip: 'Editar',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    await context.push(AppRoutes.editPet(widget.petId));
                    if (mounted) _reload();
                  },
                ),
                PopupMenuButton<void>(
                  key: const Key('pet.menu'),
                  tooltip: 'Más opciones',
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      key: const Key('pet.archive'),
                      enabled: !_changingStatus,
                      onTap: () => _archive(detail.pet),
                      child: const Text('Archivar mascota'),
                    ),
                  ],
                ),
              ],
            ],
          ),
          body: switch (snapshot) {
            AsyncSnapshot(hasError: true, :final error) => EmptyState(
                icon: Icons.error_outline,
                title: 'No se pudo cargar la mascota',
                message: error is ApiError ? error.message : null,
                actionLabel: 'Reintentar',
                onAction: _reload,
              ),
            _ when detail == null => const Center(child: CircularProgressIndicator()),
            _ => RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 32),
                  children: [
                    _Header(pet: detail.pet),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (detail.pet.isArchived) ...[
                            _ArchivedBanner(
                              pet: detail.pet,
                              loading: _changingStatus,
                              onRestore: widget.canEdit ? () => _restore(detail.pet) : null,
                            ),
                            const SizedBox(height: 16),
                          ],
                          _BiologicalRecord(pet: detail.pet),
                          if (widget.canEdit && !detail.pet.isArchived) ...[
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              key: const Key('pet.assistant'),
                              onPressed: () => context.push(AppRoutes.petAssistant(widget.petId)),
                              icon: const Icon(Icons.auto_awesome),
                              label: const Text('Preguntar al asistente IA'),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              key: const Key('pet.vision'),
                              onPressed: () => context.push(AppRoutes.petVision(widget.petId)),
                              icon: const Icon(Icons.center_focus_strong_outlined),
                              label: const Text('Analizar una foto de la piel'),
                            ),
                          ] else if (!widget.canEdit && isVeterinarian) ...[
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              key: const Key('patient.vision'),
                              onPressed: () => context.push(AppRoutes.patientVision(widget.petId)),
                              icon: const Icon(Icons.center_focus_strong_outlined),
                              label: const Text('Analizar imagen con IA'),
                            ),
                          ],
                          const SizedBox(height: 24),
                          _Clinics(clinics: detail.clinics, isOwner: widget.canEdit),
                          const SizedBox(height: 24),
                          // Permisos de historial: el dueño los da; el vet ve si tiene uno.
                          if (widget.canEdit && !detail.pet.isArchived && detail.clinics.isNotEmpty) ...[
                            HistoryAccessSection.owner(petId: widget.petId, clinics: detail.clinics),
                            const SizedBox(height: 24),
                          ] else if (!widget.canEdit && vetClinicId != null) ...[
                            HistoryAccessSection.veterinarian(petId: widget.petId, clinicId: vetClinicId),
                            const SizedBox(height: 24),
                          ],
                          MedicalHistorySection(
                            petId: widget.petId,
                            onOpen: () => context.push(
                              widget.canEdit
                                  ? AppRoutes.petMedicalHistory(widget.petId)
                                  : AppRoutes.patientMedicalHistory(widget.petId),
                            ),
                          ),
                          const SizedBox(height: 24),
                          PetConsultationsSection(
                            petId: widget.petId,
                            limit: 3,
                            onOpen: (consultation) => context.push(
                              widget.canEdit
                                  ? AppRoutes.petConsultation(widget.petId, consultation.id)
                                  : AppRoutes.consultation(consultation.id),
                            ),
                            onSeeAll: () => context.push(
                              widget.canEdit
                                  ? AppRoutes.petHistory(widget.petId)
                                  : AppRoutes.patientHistory(widget.petId),
                            ),
                            onRegister: widget.canEdit
                                ? null
                                : () => context.push(
                                    AppRoutes.newConsultation(petId: widget.petId),
                                  ),
                          ),
                          const SizedBox(height: 24),
                          PetClinicalExamsSection(
                            petId: widget.petId,
                            canRequest: !widget.canEdit,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          },
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.turquoiseSoft, AppColors.background],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: ClipOval(child: PetPhoto(pet: pet, size: 112, radius: 56)),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                pet.name,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              StatusChip(
                label: pet.species.label,
                color: AppColors.deepBlue,
                icon: PetPhoto.iconFor(pet.species),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PetCodeChip(petCode: pet.petCode),
        ],
      ),
    );
  }
}

/// Aviso de mascota archivada; el dueño puede restaurarla.
class _ArchivedBanner extends StatelessWidget {
  const _ArchivedBanner({required this.pet, required this.loading, this.onRestore});

  final Pet pet;
  final bool loading;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final since = pet.archivedAt == null ? '' : ' el ${Formatters.date(pet.archivedAt!)}';
    return AppCard(
      key: const Key('pet.archivedBanner'),
      color: AppColors.field,
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              onRestore == null
                  ? 'El dueño archivó esta mascota$since: no se le pueden abrir consultas.'
                  : 'Archivada$since. Su historia se conserva y no cuenta para tu plan.',
            ),
          ),
          if (onRestore != null)
            TextButton(
              key: const Key('pet.restore'),
              onPressed: loading ? null : onRestore,
              child: const Text('Restaurar'),
            ),
        ],
      ),
    );
  }
}

class _BiologicalRecord extends StatelessWidget {
  const _BiologicalRecord({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      InfoTile(label: 'Especie', value: pet.species.label, icon: PetPhoto.iconFor(pet.species)),
      InfoTile(
        label: 'Raza',
        value: pet.breed?.isNotEmpty == true ? pet.breed! : 'Sin registrar',
        icon: Icons.category_outlined,
      ),
      InfoTile(
        label: 'Sexo biológico',
        value: pet.sex?.label ?? 'Sin registrar',
        icon: pet.sex == PetSex.female ? Icons.female : Icons.male,
      ),
      InfoTile(
        label: 'Edad',
        value: pet.birthDate == null ? 'Sin registrar' : Formatters.age(pet.birthDate!),
        icon: Icons.cake_outlined,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Ficha biológica'),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [for (final t in tiles) SizedBox(width: width, child: t)],
            );
          },
        ),
      ],
    );
  }
}

class _Clinics extends StatelessWidget {
  const _Clinics({required this.clinics, required this.isOwner});

  final List<Clinic> clinics;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Centros veterinarios'),
        const SizedBox(height: 8),
        if (clinics.isEmpty)
          AppCard(
            color: AppColors.turquoiseSoft,
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.deepBlue),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isOwner
                        ? 'Aún no está registrada en ninguna clínica. Comparte su ID con tu veterinario para que la registre como paciente.'
                        : 'No está registrada en ninguna clínica.',
                    style: text.bodySmall?.copyWith(color: AppColors.navy),
                  ),
                ),
              ],
            ),
          )
        else
          for (final clinic in clinics) ...[
            AppCard(
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.navy,
                    child: Icon(Icons.local_hospital, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          clinic.name,
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        if (clinic.address != null && clinic.address!.isNotEmpty)
                          Text(
                            clinic.address!,
                            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                          ),
                        if (clinic.phoneNumber != null && clinic.phoneNumber!.isNotEmpty)
                          Text(
                            clinic.phoneNumber!,
                            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
