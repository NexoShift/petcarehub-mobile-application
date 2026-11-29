import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../iam/application/iam_store.dart';
import '../../../clinical_attention/application/consultations_store.dart';
import '../../../clinical_attention/domain/model/value_objects/clinical_summary.dart';
import '../../../clinical_attention/domain/model/value_objects/consultation_status.dart';
import '../../../profiles/application/clinic_patients_store.dart';
import '../../../profiles/application/pet_owner_contacts_store.dart';
import '../../../profiles/application/pets_store.dart' show LoadStatus;
import '../../../profiles/application/profiles_store.dart';
import '../../../profiles/domain/model/species.dart';
import '../../../profiles/presentation/widgets/register_patient_sheet.dart';
import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../../subscriptions/presentation/widgets/plan_required_banner.dart';
import '../widgets/patient_card.dart';

/// MM-13 Directorio de pacientes de la clínica: pestaña "Pacientes" del
/// veterinario e inicio del administrador.
class PatientsDirectoryView extends StatefulWidget {
  const PatientsDirectoryView({super.key, this.actions = const []});

  /// Arriba a la derecha (el avatar que abre el perfil).
  final List<Widget> actions;

  @override
  State<PatientsDirectoryView> createState() => _PatientsDirectoryViewState();
}

class _PatientsDirectoryViewState extends State<PatientsDirectoryView> {
  /// Filtro "En atención": solo pacientes con una consulta programada o en curso.
  bool _onlyOpen = false;
  DateTime? _updatedAt;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    final clinicId = context.read<ProfilesStore>().clinicId;
    if (clinicId == null) return;
    final canAttend = context.read<IamStore>().session?.isVeterinarian ?? false;
    final patients = context.read<ClinicPatientsStore>();
    final consultations = context.read<ConsultationsStore>();
    await patients.load(clinicId, force: force);
    // Las consultas de todos permiten el filtro "En atención" y el resumen del día.
    if (canAttend) {
      await consultations.loadForPets([for (final p in patients.allPatients) p.id], force: force);
    }
    if (mounted) setState(() => _updatedAt = DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfilesStore>();
    final store = context.watch<ClinicPatientsStore>();
    final session = context.watch<IamStore>().session;
    final vet = profiles.veterinarian;
    final clinicId = profiles.clinicId;
    final text = Theme.of(context).textTheme;

    final header = Container(
      color: AppColors.navy,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pacientes clínicos',
                      style: text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      vet != null
                          ? 'Dr(a). ${vet.fullName}${vet.licenseNumber == null ? '' : ' (CMVP ${vet.licenseNumber})'}'
                          : (session?.isClinicAdmin ?? false)
                              ? profiles.clinic?.name ?? 'Administración'
                              : 'Médico veterinario',
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppColors.turquoise),
                    ),
                  ],
                ),
              ),
              ...widget.actions,
            ],
          ),
          if (clinicId != null) ...[
            const SizedBox(height: 16),
            TextField(
              key: const Key('patients.search'),
              onChanged: store.search,
              style: const TextStyle(color: AppColors.text),
              decoration: const InputDecoration(
                fillColor: Colors.white,
                hintText: 'Buscar por mascota, dueño o ID',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ],
        ],
      ),
    );

    Widget body;
    if (clinicId == null) {
      body = const EmptyState(
        icon: Icons.badge_outlined,
        title: 'Tu perfil aún no está listo',
        message:
            'El administrador de tu clínica debe registrar tu perfil de veterinario desde la web.',
      );
    } else if (store.status == LoadStatus.error) {
      body = EmptyState(
        icon: Icons.wifi_off,
        title: 'No se pudieron cargar los pacientes',
        message: store.error,
        actionLabel: 'Reintentar',
        onAction: () => _load(force: true),
      );
    } else if (store.status != LoadStatus.loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final canAttend = session?.isVeterinarian ?? false;
      final consultations = context.watch<ConsultationsStore>();
      final owners = context.watch<PetOwnerContactsStore>();
      final today = DateUtils.dateOnly(DateTime.now());
      bool isOpen(int petId) =>
          ClinicalSummary.of(consultations.consultationsOf(petId) ?? const [], clinicId: clinicId)
              .openConsultation !=
          null;
      final openCount = canAttend ? store.allPatients.where((p) => isOpen(p.id)).length : 0;
      final attendedToday = canAttend
          ? consultations
              .ofClinic(clinicId)
              .where((c) =>
                  c.status == ConsultationStatus.completed &&
                  c.completedAt != null &&
                  DateUtils.dateOnly(c.completedAt!.toLocal()) == today)
              .length
          : 0;
      final patients = store
          .filtered(
            alsoMatches: (pet, q) {
              final owner = owners.ownerOf(pet.ownerId);
              return owner != null && '${owner.firstName} ${owner.lastName}'.toLowerCase().contains(q);
            },
          )
          .where((p) => !_onlyOpen || isOpen(p.id))
          .toList();
      body = RefreshIndicator(
        onRefresh: () => _load(force: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            const PlanRequiredBanner(
              message: 'Con el plan de la clínica agregas veterinarios y usas la IA en consulta.',
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filter(store, null, 'Todos (${store.allPatients.length})'),
                  for (final s in Species.values) _filter(store, s, '${s.label}s (${store.countOf(s)})'),
                  if (canAttend)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        key: const Key('patients.filter.open'),
                        label: Text('En atención ($openCount)'),
                        selected: _onlyOpen,
                        onSelected: (value) => setState(() => _onlyOpen = value),
                        selectedColor: AppColors.turquoise,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: _onlyOpen ? Colors.white : AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${Formatters.count(store.allPatients.length, 'paciente registrado', 'pacientes registrados')}'
                    '${canAttend ? ' · ${Formatters.count(attendedToday, 'atendido', 'atendidos')} hoy' : ''}',
                    key: const Key('patients.summary'),
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ),
                if (_updatedAt != null)
                  Text(
                    'Actualizado ${Formatters.time(_updatedAt!)}',
                    style: text.bodySmall?.copyWith(color: AppColors.turquoise, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (store.allPatients.isEmpty)
              const EmptyState(
                icon: Icons.groups_outlined,
                title: 'Aún no tienes pacientes',
                message: 'Registra uno con el ID que te da el tutor de la mascota.',
              )
            else if (patients.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Ningún paciente coincide con la búsqueda.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
              )
            else
              for (final pet in patients) ...[
                PatientCard(
                  key: ValueKey(pet.id),
                  pet: pet,
                  clinicId: clinicId,
                  canAttend: canAttend,
                ),
                const SizedBox(height: 14),
              ],
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [header, Expanded(child: body)]),
      ),
      floatingActionButton: clinicId == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('patients.register'),
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              onPressed: () => showRegisterPatientSheet(context, clinicId: clinicId),
              icon: const Icon(Icons.add),
              label: const Text('Registrar paciente'),
            ),
    );
  }

  Widget _filter(ClinicPatientsStore store, Species? species, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: store.speciesFilter == species,
        onSelected: (_) => store.filterBySpecies(species),
        selectedColor: AppColors.navy,
        labelStyle: TextStyle(
          color: store.speciesFilter == species ? Colors.white : AppColors.text,
          fontWeight: FontWeight.w600,
        ),
        showCheckmark: false,
      ),
    );
  }
}
