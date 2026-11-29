import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/app_card.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../application/medical_history_store.dart';
import '../../domain/model/history_entry.dart';
import '../../domain/model/medical_history.dart';
import '../medical_history_error_messages.dart';
import '../widgets/allergy_form_sheet.dart';
import '../widgets/allergy_tile.dart';
import '../widgets/history_form_sheet.dart';
import '../widgets/vaccination_form_sheet.dart';

/// Historia médica de la mascota: alergias, vacunas y línea de tiempo.
///
/// El dueño y el veterinario registran alergias; solo el veterinario registra
/// vacunas ([canRecordVaccinations]).
class MedicalHistoryView extends StatefulWidget {
  const MedicalHistoryView({
    super.key,
    required this.petId,
    this.canRecordVaccinations = false,
    this.onOpenConsultation,
  });

  final int petId;
  final bool canRecordVaccinations;

  /// Abre la consulta de un hito de la línea de tiempo.
  final ValueChanged<int>? onOpenConsultation;

  @override
  State<MedicalHistoryView> createState() => _MedicalHistoryViewState();
}

class _MedicalHistoryViewState extends State<MedicalHistoryView> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load({bool force = true}) =>
      context.read<MedicalHistoryStore>().load(widget.petId, force: force);

  Widget? _fab() {
    final store = context.read<MedicalHistoryStore>();
    // La hoja se abre en otra ruta: se le pasa el mismo store.
    Widget provider(Widget child) => ChangeNotifierProvider.value(value: store, child: child);
    return switch (_tabs.index) {
      0 => FloatingActionButton.extended(
        key: const Key('history.addAllergy'),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        onPressed: () => showHistoryFormSheet(
          context,
          builder: (_) => provider(AllergyFormSheet(petId: widget.petId)),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Agregar alergia'),
      ),
      1 when widget.canRecordVaccinations => FloatingActionButton.extended(
        key: const Key('history.addVaccination'),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        onPressed: () => showHistoryFormSheet(
          context,
          builder: (_) => provider(VaccinationFormSheet(petId: widget.petId)),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Registrar vacuna'),
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MedicalHistoryStore>();
    final history = store.historyOf(widget.petId);
    final error = store.errorOf(widget.petId);

    Widget body;
    if (error != null && history == null) {
      body = EmptyState(
        icon: Icons.lock_outline,
        title: 'No se pudo cargar la historia',
        message: medicalHistoryErrorMessage(error),
        actionLabel: 'Reintentar',
        onAction: _load,
      );
    } else if (history == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = TabBarView(
        controller: _tabs,
        children: [_allergies(history), _vaccinations(history), _timeline(history)],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Historial médico'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'Alergias${history == null ? '' : ' (${history.allergies.length})'}'),
            Tab(text: 'Vacunas${history == null ? '' : ' (${history.vaccinations.length})'}'),
            const Tab(text: 'Línea de tiempo'),
          ],
        ),
      ),
      body: body,
      floatingActionButton: history == null ? null : _fab(),
    );
  }

  Widget _list(List<Widget> children, {required String empty, required IconData icon}) =>
      RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: children.isEmpty
              ? [EmptyState(icon: icon, title: empty)]
              : [
                  for (final child in children) ...[child, const SizedBox(height: 12)],
                ],
        ),
      );

  Widget _allergies(MedicalHistory history) => _list(
    [for (final a in history.allergiesBySeverity) AllergyTile(allergy: a)],
    empty: 'Sin alergias registradas',
    icon: Icons.health_and_safety_outlined,
  );

  Widget _vaccinations(MedicalHistory history) {
    final today = DateTime.now();
    return _list(
      [for (final v in history.vaccinationsByDate) VaccinationTile(vaccination: v, today: today)],
      empty: 'Sin vacunas registradas',
      icon: Icons.vaccines_outlined,
    );
  }

  Widget _timeline(MedicalHistory history) {
    final text = Theme.of(context).textTheme;
    return _list(
      [
        for (final entry in history.timeline)
          AppCard(
            onTap: entry.consultationId == null || widget.onOpenConsultation == null
                ? null
                : () => widget.onOpenConsultation!(entry.consultationId!),
            child: Row(
              children: [
                Icon(
                  entry.type == HistoryEntryType.consultationCompleted
                      ? Icons.medical_services_outlined
                      : Icons.biotech_outlined,
                  color: AppColors.turquoise,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.type.label, style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                      if (entry.summary != null) Text(entry.summary!),
                      Text(
                        Formatters.dateTime(entry.occurredAt),
                        style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
      empty: 'Aún no hay hitos: aparecen al finalizar consultas y validar exámenes',
      icon: Icons.timeline,
    );
  }
}
