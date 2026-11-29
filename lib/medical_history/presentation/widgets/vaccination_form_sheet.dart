import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/widgets/labeled_field.dart';
import '../../application/medical_history_store.dart';
import '../../domain/model/commands/record_vaccination_command.dart';
import '../../domain/model/medical_history_field_limits.dart';
import 'history_form_sheet.dart';

/// Registrar una vacuna aplicada (solo el veterinario).
class VaccinationFormSheet extends StatefulWidget {
  const VaccinationFormSheet({super.key, required this.petId, this.today});

  final int petId;

  /// Fecha de hoy; se inyecta en los tests.
  final DateTime? today;

  @override
  State<VaccinationFormSheet> createState() => _VaccinationFormSheetState();
}

class _VaccinationFormSheetState extends State<VaccinationFormSheet> {
  final _name = TextEditingController();
  final _batch = TextEditingController();
  final _notes = TextEditingController();
  late final DateTime _today = widget.today ?? DateTime.now();
  late DateTime _appliedOn = _today;
  DateTime? _nextDoseOn;
  int? _dose;

  @override
  void dispose() {
    _name.dispose();
    _batch.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickApplied() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _appliedOn,
      firstDate: DateTime(_today.year - 20),
      lastDate: _today,
    );
    if (picked != null) setState(() => _appliedOn = picked);
  }

  Future<void> _pickNext() async {
    final first = _appliedOn.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDoseOn ?? DateTime(_appliedOn.year + 1, _appliedOn.month, _appliedOn.day),
      firstDate: first,
      lastDate: DateTime(_today.year + 5),
    );
    if (picked != null) setState(() => _nextDoseOn = picked);
  }

  Future<void> _submit() => context.read<MedicalHistoryStore>().recordVaccination(
    RecordVaccinationCommand(
      petId: widget.petId,
      vaccineName: _name.text,
      doseNumber: _dose,
      appliedOn: _appliedOn,
      nextDoseOn: _nextDoseOn,
      batchNumber: _batch.text,
      notes: _notes.text,
      today: _today,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return HistoryFormSheet(
      title: 'Registrar vacuna',
      submitLabel: 'Guardar vacuna',
      onSubmit: () async => _submit(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(
            label: 'Vacuna *',
            child: TextField(
              key: const Key('vaccination.name'),
              controller: _name,
              maxLength: MedicalHistoryFieldLimits.vaccineName,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Ej.: Antirrábica, Séxtuple'),
            ),
          ),
          LabeledField(
            label: 'Dosis',
            hint: 'Opcional',
            child: DropdownButtonFormField<int?>(
              key: const Key('vaccination.dose'),
              initialValue: _dose,
              items: [
                const DropdownMenuItem(child: Text('Sin indicar')),
                for (var i = 1; i <= MedicalHistoryFieldLimits.maxDoseNumber; i++)
                  DropdownMenuItem(value: i, child: Text('Dosis $i')),
              ],
              onChanged: (value) => _dose = value,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Aplicada *',
                  child: OutlinedButton.icon(
                    key: const Key('vaccination.appliedOn'),
                    onPressed: _pickApplied,
                    icon: const Icon(Icons.event),
                    label: Text(Formatters.date(_appliedOn)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LabeledField(
                  label: 'Refuerzo',
                  hint: 'Opcional',
                  child: OutlinedButton.icon(
                    key: const Key('vaccination.nextDoseOn'),
                    onPressed: _pickNext,
                    icon: const Icon(Icons.event_repeat),
                    label: Text(_nextDoseOn == null ? 'Sin fecha' : Formatters.date(_nextDoseOn!)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LabeledField(
            label: 'Lote',
            hint: 'Opcional',
            child: TextField(
              key: const Key('vaccination.batch'),
              controller: _batch,
              maxLength: MedicalHistoryFieldLimits.batchNumber,
            ),
          ),
          LabeledField(
            label: 'Notas',
            hint: 'Opcional',
            child: TextField(
              key: const Key('vaccination.notes'),
              controller: _notes,
              minLines: 2,
              maxLines: 4,
              maxLength: MedicalHistoryFieldLimits.notes,
              textCapitalization: TextCapitalization.sentences,
            ),
          ),
        ],
      ),
    );
  }
}
