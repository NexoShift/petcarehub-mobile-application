import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/domain/api_error.dart';
import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/section_header.dart';
import '../../application/history_access_store.dart';
import '../../domain/model/clinic.dart';
import '../../domain/model/history_access_grant.dart';

/// Permisos para ver el historial completo.
///
/// Cada clínica ve solo lo que ella registró. El dueño, desde la app, puede
/// darle a una clínica acceso temporal (1 a 72 h) a todo el historial.
/// El veterinario solo ve si tiene permiso; no puede pedirlo desde aquí.
class HistoryAccessSection extends StatefulWidget {
  const HistoryAccessSection.owner({super.key, required this.petId, required this.clinics})
      : vetClinicId = null;

  const HistoryAccessSection.veterinarian({super.key, required this.petId, required int clinicId})
      : vetClinicId = clinicId,
        clinics = const [];

  final int petId;
  final List<Clinic> clinics;

  /// Clínica del veterinario; null en la vista del dueño.
  final int? vetClinicId;

  @override
  State<HistoryAccessSection> createState() => _HistoryAccessSectionState();
}

class _HistoryAccessSectionState extends State<HistoryAccessSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<HistoryAccessStore>().load(widget.petId);
    });
  }

  Future<void> _grant(Clinic clinic) async {
    final hours = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => _HoursSheet(clinicName: clinic.name),
    );
    if (hours == null || !mounted) return;
    await _run(
      () => context.read<HistoryAccessStore>().grant(petId: widget.petId, clinicId: clinic.id, hours: hours),
      '${clinic.name} puede ver el historial completo por $hours h.',
    );
  }

  Future<void> _revoke(Clinic clinic, HistoryAccessGrant grant) => _run(
        () => context.read<HistoryAccessStore>().revoke(petId: widget.petId, grant: grant),
        'Acceso de ${clinic.name} revocado.',
      );

  Future<void> _run(Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on ApiError catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error.isConflict
                ? 'La mascota no es paciente de esa clínica.'
                : error.isNetworkError
                    ? error.message
                    : 'No se pudo actualizar el permiso.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HistoryAccessStore>();
    final vetClinicId = widget.vetClinicId;
    if (vetClinicId != null) return _vetBanner(store.activeGrant(petId: widget.petId, clinicId: vetClinicId));
    if (widget.clinics.isEmpty) return const SizedBox.shrink();

    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Compartir historial completo'),
        const SizedBox(height: 4),
        Text(
          'Cada clínica ve solo lo que ella registró. Dale acceso temporal a todo el historial '
          'cuando la atiendan en otra clínica o en una emergencia.',
          style: muted,
        ),
        const SizedBox(height: 8),
        for (final clinic in widget.clinics) ...[
          Builder(
            builder: (context) {
              final grant = store.activeGrant(petId: widget.petId, clinicId: clinic.id);
              final busy = store.busyClinicId == clinic.id;
              return AppCard(
                key: Key('access.clinic.${clinic.id}'),
                child: Row(
                  children: [
                    Icon(
                      grant == null ? Icons.lock_outline : Icons.lock_open,
                      color: grant == null ? AppColors.textMuted : AppColors.success,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(clinic.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          Text(
                            grant == null
                                ? 'Solo ve sus propias consultas'
                                : 'Ve todo hasta el ${Formatters.dateTime(grant.expiresAt)}',
                            style: muted,
                          ),
                        ],
                      ),
                    ),
                    if (busy)
                      const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                    else if (grant == null)
                      TextButton(
                        key: Key('access.grant.${clinic.id}'),
                        onPressed: () => _grant(clinic),
                        child: const Text('Compartir'),
                      )
                    else
                      TextButton(
                        key: Key('access.revoke.${clinic.id}'),
                        onPressed: () => _revoke(clinic, grant),
                        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                        child: const Text('Revocar'),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _vetBanner(HistoryAccessGrant? grant) {
    return AppCard(
      key: const Key('access.vetBanner'),
      color: grant == null ? AppColors.field : AppColors.turquoiseSoft,
      child: Row(
        children: [
          Icon(grant == null ? Icons.lock_outline : Icons.lock_open, color: AppColors.navy),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              grant == null
                  ? 'Ves solo lo que registró tu clínica. Para ver el historial completo, pide permiso '
                      'al dueño: lo da desde su app, por unas horas.'
                  : 'El dueño compartió el historial completo hasta el ${Formatters.dateTime(grant.expiresAt)}.',
            ),
          ),
        ],
      ),
    );
  }
}

class _HoursSheet extends StatelessWidget {
  const _HoursSheet({required this.clinicName});

  final String clinicName;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '¿Por cuánto tiempo?',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
          ),
          const SizedBox(height: 4),
          Text(
            '$clinicName podrá ver consultas, exámenes y vacunas de otras clínicas. '
            'Puedes revocarlo cuando quieras.',
            style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final hours in HistoryAccessGrant.hourOptions)
                ActionChip(
                  key: Key('access.hours.$hours'),
                  label: Text(hours < 24 ? '$hours h' : '${hours ~/ 24} día${hours == 24 ? '' : 's'}'),
                  onPressed: () => Navigator.pop(context, hours),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
