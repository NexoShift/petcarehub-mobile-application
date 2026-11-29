import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/formatters.dart';
import '../../../shared/presentation/widgets/labeled_field.dart';
import '../../domain/model/commands/register_treatment_command.dart';
import '../../domain/model/value_objects/clinical_field_limits.dart';
import '../form_validation.dart';
import 'clinical_form_sheet.dart';
import 'clinical_text_field.dart';

/// Formulario de un tratamiento: qué se hace, cómo y desde/hasta cuándo.
class TreatmentFormSheet extends StatefulWidget {
  const TreatmentFormSheet({
    super.key,
    required this.consultationId,
    required this.onSubmit,
    this.today,
  });

  final int consultationId;
  final Future<bool> Function(RegisterTreatmentCommand Function() build) onSubmit;

  /// Fecha de inicio por defecto (hoy). Se inyecta en los tests.
  final DateTime? today;

  @override
  State<TreatmentFormSheet> createState() => _TreatmentFormSheetState();
}

class _TreatmentFormSheetState extends State<TreatmentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _instruction = TextEditingController();
  late DateTime _startDate = widget.today ?? DateTime.now();
  DateTime? _endDate;

  @override
  void dispose() {
    _description.dispose();
    _instruction.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool start}) async {
    final initial = start ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: start ? DateTime(initial.year - 1) : _startDate,
      lastDate: DateTime(initial.year + 2),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<bool> _submit() async {
    if (!validateAndReveal(_formKey)) return false;
    return widget.onSubmit(
      () => RegisterTreatmentCommand(
        consultationId: widget.consultationId,
        description: _description.text,
        instruction: _instruction.text,
        startDate: _startDate,
        endDate: _endDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClinicalFormSheet(
      title: 'Agregar tratamiento',
      subtitle: 'Indicación terapéutica para el tutor',
      submitLabel: 'Agregar tratamiento',
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClinicalTextField(
              fieldKey: const Key('treatment.description'),
              label: 'Tratamiento',
              hintText: 'Ej.: baños con champú de clorhexidina',
              controller: _description,
              maxLength: ClinicalFieldLimits.treatmentDescription,
              requiredMessage: 'Describe el tratamiento.',
              minLines: 2,
            ),
            const SizedBox(height: 8),
            ClinicalTextField(
              fieldKey: const Key('treatment.instruction'),
              label: 'Instrucciones',
              hintText: 'Ej.: dos veces por semana, dejar actuar 10 minutos',
              controller: _instruction,
              maxLength: ClinicalFieldLimits.treatmentInstruction,
              requiredMessage: 'Indica cómo aplicar el tratamiento.',
              minLines: 2,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: LabeledField(
                    label: 'Inicio *',
                    child: OutlinedButton.icon(
                      key: const Key('treatment.startDate'),
                      onPressed: () => _pick(start: true),
                      icon: const Icon(Icons.event),
                      label: Text(Formatters.date(_startDate)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LabeledField(
                    label: 'Fin',
                    hint: 'Opcional',
                    child: OutlinedButton.icon(
                      key: const Key('treatment.endDate'),
                      onPressed: () => _pick(start: false),
                      icon: const Icon(Icons.event_available),
                      label: Text(_endDate == null ? 'Sin fecha' : Formatters.date(_endDate!)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
