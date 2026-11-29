import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/empty_state.dart';
import '../../application/consultations_store.dart';
import '../clinical_error_messages.dart';
import '../widgets/therapeutic_plan_section.dart';

/// Tratamientos y recetas de la mascota, agrupados por consulta (dueño).
class PetTreatmentsView extends StatefulWidget {
  const PetTreatmentsView({super.key, required this.petId, this.onOpenConsultation});

  final int petId;
  final ValueChanged<int>? onOpenConsultation;

  @override
  State<PetTreatmentsView> createState() => _PetTreatmentsViewState();
}

class _PetTreatmentsViewState extends State<PetTreatmentsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ConsultationsStore>().loadForPet(widget.petId, force: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ConsultationsStore>();
    final consultations = store.consultationsOf(widget.petId);
    final error = store.errorOf(widget.petId);
    final text = Theme.of(context).textTheme;

    Widget body;
    if (consultations == null && error != null) {
      body = EmptyState(icon: Icons.wifi_off, title: 'No se pudieron cargar', message: clinicalErrorMessage(error));
    } else if (consultations == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final withPlan = consultations.where((c) => c.hasTherapeuticPlan).toList();
      body = withPlan.isEmpty
          ? const EmptyState(
              icon: Icons.medication_outlined,
              title: 'Sin tratamientos ni recetas',
              message: 'Aparecen aquí cuando el veterinario los registra en una consulta.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final c in withPlan) ...[
                  InkWell(
                    onTap: widget.onOpenConsultation == null ? null : () => widget.onOpenConsultation!(c.id),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${c.mainDiagnosis ?? c.reason} · ${Formatters.date(c.date)}',
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                      ),
                    ),
                  ),
                  TherapeuticPlanSection(treatments: c.treatments, prescriptions: c.prescriptions),
                  const SizedBox(height: 24),
                ],
              ],
            );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Tratamientos y recetas')),
      body: body,
    );
  }
}
