import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../clinical_attention/application/consultations_store.dart';
import '../../../clinical_attention/domain/model/aggregates/clinical_consultation.dart';
import '../../../clinical_attention/domain/model/value_objects/clinical_summary.dart';
import '../../../medical_history/application/medical_history_store.dart';
import '../../../medical_history/domain/model/allergy.dart';
import '../../../medical_history/domain/model/medical_history.dart';
import '../../../profiles/application/pet_owner_contacts_store.dart';
import '../../../profiles/domain/model/pet.dart';
import '../../../profiles/domain/model/pet_sex.dart';
import '../../../profiles/presentation/widgets/pet_photo.dart';
import '../../../shared/infrastructure/link_launcher.dart';
import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/status_chip.dart';

/// Tarjeta de paciente del directorio (MM-13). Junta datos de tres contextos,
/// cada uno con su store: Profiles (mascota y dueño), Clinical Attention
/// (consultas, tratamiento, peso) y Medical History (alergias y vacunas).
///
/// Solo muestra lo que el backend tiene: si un dato no existe, no aparece.
class PatientCard extends StatefulWidget {
  const PatientCard({super.key, required this.pet, required this.clinicId, this.canAttend = true, this.now});

  final Pet pet;
  final int clinicId;

  /// El veterinario ve las consultas y puede abrir una; el administrador solo la ficha.
  final bool canAttend;

  /// Para los tests.
  final DateTime? now;

  @override
  State<PatientCard> createState() => _PatientCardState();
}

class _PatientCardState extends State<PatientCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PetOwnerContactsStore>().load(widget.pet.ownerId);
      context.read<MedicalHistoryStore>().load(widget.pet.id);
      if (widget.canAttend) context.read<ConsultationsStore>().loadForPet(widget.pet.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    final now = widget.now ?? DateTime.now();
    final owner = context.watch<PetOwnerContactsStore>().ownerOf(pet.ownerId);
    final history = context.watch<MedicalHistoryStore>().historyOf(pet.id);
    final consultations = widget.canAttend
        ? context.watch<ConsultationsStore>().consultationsOf(pet.id)
        : null;
    final summary = consultations == null
        ? null
        : ClinicalSummary.of(consultations, clinicId: widget.clinicId, now: now);
    final open = summary?.openConsultation;
    final text = Theme.of(context).textTheme;

    // Tocar la tarjeta abre la ficha, igual que "Ver ficha".
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('patientCard.${pet.id}'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push(AppRoutes.patient(pet.id)),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: open != null ? AppColors.turquoise : AppColors.border),
            boxShadow: const [BoxShadow(color: Color(0x0F032B59), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _topBadge(open, history, now)),
                  const SizedBox(width: 8),
                  StatusChip(label: '#${pet.petCode}', color: AppColors.deepBlue),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ClipOval(child: PetPhoto(pet: pet, size: 56, radius: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                pet.name,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            if (pet.sex != null) ...[
                              const SizedBox(width: 4),
                              Icon(
                                pet.sex == PetSex.male ? Icons.male : Icons.female,
                                size: 18,
                                semanticLabel: pet.sex!.label,
                                color: pet.sex == PetSex.male ? AppColors.deepBlue : const Color(0xFFD6408B),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          pet.speciesAndBreed,
                          style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (pet.birthDate != null) _pill(Formatters.age(pet.birthDate!, now: now)),
                            if (summary?.latestWeightKg != null)
                              _pill(Formatters.weight(summary!.latestWeightKg!)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (owner != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.field, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Dueño: ${owner.firstName} ${owner.lastName}'.trim(),
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: AppColors.text),
                        ),
                      ),
                      if (owner.phoneNumber != null && owner.phoneNumber!.trim().isNotEmpty)
                        TextButton.icon(
                          key: Key('patientCard.call.${pet.id}'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.navy,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                          onPressed: () => context.read<LinkLauncher>().open(
                            Uri(scheme: 'tel', path: owner.phoneNumber!.replaceAll(RegExp(r'[^0-9+]'), '')),
                          ),
                          icon: const Icon(Icons.call_outlined, size: 16),
                          label: Text(owner.phoneNumber!),
                        ),
                    ],
                  ),
                ),
              ],
              if (open != null) ...[
                const SizedBox(height: 10),
                _row(
                  Icons.assignment_outlined,
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Motivo: ',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: open.reason),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ),
              ] else if (summary?.lastCompleted != null) ...[
                const SizedBox(height: 10),
                _row(
                  Icons.history,
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Última consulta: ',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text:
                              '${Formatters.date(summary!.lastCompleted!.date)}'
                              '${summary.lastCompleted!.mainDiagnosis == null ? '' : ' (${summary.lastCompleted!.mainDiagnosis})'}',
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ),
              ],
              if (summary?.activeTreatment case final progress?) ...[
                const SizedBox(height: 8),
                Container(
                  key: Key('patientCard.treatment.${pet.id}'),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.turquoiseSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 8, color: AppColors.turquoise),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tratamiento activo: ${progress.treatment.description}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
                        ),
                      ),
                      Text(
                        progress.totalDays == null
                            ? 'Día ${progress.day}'
                            : 'Día ${progress.day}/${progress.totalDays}',
                        style: text.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.turquoise,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (history?.nextBooster case final next?)
                if (!_dateOnly(next.nextDoseOn!).isBefore(_dateOnly(now))) ...[
                  const SizedBox(height: 8),
                  _row(
                    Icons.vaccines_outlined,
                    Text(
                      'Próx. vacuna: ${next.vaccineName} · ${_inDays(next.nextDoseOn!, now)}',
                      style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: Key('patientCard.open.${pet.id}'),
                      onPressed: () => context.push(AppRoutes.patient(pet.id)),
                      icon: const Icon(Icons.badge_outlined, size: 18),
                      label: const Text('Ver ficha'),
                    ),
                  ),
                  if (widget.canAttend) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        key: Key('patientCard.consult.${pet.id}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: open == null ? AppColors.deepBlue : AppColors.navy,
                          foregroundColor: AppColors.surface,
                        ),
                        onPressed: () => context.push(
                          open == null
                              ? AppRoutes.newConsultation(petId: pet.id)
                              : AppRoutes.consultation(open.id),
                        ),
                        icon: Icon(open == null ? Icons.add : Icons.play_arrow, size: 18),
                        label: Text(
                          open == null
                              ? 'Nueva consulta'
                              : open.isInProgress
                              ? 'Continuar'
                              : 'Iniciar consulta',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// La etiqueta de arriba: lo más urgente primero (en atención, alergia, vacunas).
  Widget _topBadge(ClinicalConsultation? open, MedicalHistory? history, DateTime now) {
    if (open != null) {
      final since = open.startedAt ?? open.createdAt;
      return Align(
        alignment: Alignment.centerLeft,
        child: StatusChip(
          key: Key('patientCard.badge.${widget.pet.id}'),
          icon: open.isInProgress ? Icons.play_circle_fill : Icons.schedule,
          label: '${open.isInProgress ? 'En consulta' : 'En sala de espera'} · ${_ago(since, now)}',
          color: AppColors.turquoise,
        ),
      );
    }
    final allergy = history?.allergiesBySeverity.firstOrNull;
    if (allergy != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: StatusChip(
          key: Key('patientCard.badge.${widget.pet.id}'),
          icon: Icons.warning_amber_rounded,
          label: 'Alergia: ${allergy.allergen}',
          color: allergy.severity == AllergySeverity.mild ? AppColors.warning : AppColors.danger,
        ),
      );
    }
    final next = history?.nextBooster;
    if (next != null) {
      final overdue = _dateOnly(next.nextDoseOn!).isBefore(_dateOnly(now));
      return Align(
        alignment: Alignment.centerLeft,
        child: StatusChip(
          key: Key('patientCard.badge.${widget.pet.id}'),
          icon: overdue ? Icons.event_busy : Icons.verified_outlined,
          label: overdue ? 'Vacuna vencida: ${next.vaccineName}' : 'Vacunas al día',
          color: overdue ? AppColors.warning : AppColors.success,
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: AppColors.turquoiseSoft, borderRadius: BorderRadius.circular(999)),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.navy),
    ),
  );

  Widget _row(IconData icon, Widget child) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: AppColors.turquoise),
      const SizedBox(width: 8),
      Expanded(child: child),
    ],
  );

  static DateTime _dateOnly(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static String _ago(DateTime since, DateTime now) {
    final minutes = now.difference(since.toLocal()).inMinutes;
    if (minutes < 1) return 'Ahora';
    if (minutes < 60) return 'Hace $minutes min';
    final hours = minutes ~/ 60;
    if (hours < 24) return 'Hace $hours h';
    return 'Desde ${Formatters.date(since)}';
  }

  static String _inDays(DateTime date, DateTime now) {
    final days = _dateOnly(date).difference(_dateOnly(now)).inDays;
    if (days == 0) return 'hoy';
    if (days == 1) return 'mañana';
    return 'en $days días';
  }
}
