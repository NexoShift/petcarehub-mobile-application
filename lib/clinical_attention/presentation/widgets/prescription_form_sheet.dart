import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/theme/app_colors.dart';
import '../../domain/model/commands/register_prescription_command.dart';
import '../../domain/model/value_objects/clinical_field_limits.dart';
import '../form_validation.dart';
import 'clinical_action_button.dart';
import 'clinical_form_sheet.dart';
import 'clinical_text_field.dart';

/// Campos de un medicamento de la receta.
class _MedicationFields {
  final name = TextEditingController();
  final dosage = TextEditingController();
  final frequency = TextEditingController();
  final duration = TextEditingController();
  final indication = TextEditingController();

  MedicationItem build() => MedicationItem(
    name: name.text,
    dosage: dosage.text,
    frequency: frequency.text,
    duration: duration.text,
    indication: indication.text,
  );

  void dispose() {
    for (final c in [name, dosage, frequency, duration, indication]) {
      c.dispose();
    }
  }
}

/// Receta con uno o más medicamentos. Se emite completa y no se edita después.
class PrescriptionFormSheet extends StatefulWidget {
  const PrescriptionFormSheet({super.key, required this.consultationId, required this.onSubmit});

  final int consultationId;
  final Future<bool> Function(RegisterPrescriptionCommand Function() build) onSubmit;

  @override
  State<PrescriptionFormSheet> createState() => _PrescriptionFormSheetState();
}

class _PrescriptionFormSheetState extends State<PrescriptionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _generalInstruction = TextEditingController();
  final List<_MedicationFields> _medications = [_MedicationFields()];

  @override
  void dispose() {
    _generalInstruction.dispose();
    for (final m in _medications) {
      m.dispose();
    }
    super.dispose();
  }

  void _addMedication() => setState(() => _medications.add(_MedicationFields()));

  void _removeMedication(int index) => setState(() => _medications.removeAt(index).dispose());

  Future<bool> _submit() async {
    if (!validateAndReveal(_formKey)) return false;
    return widget.onSubmit(
      () => RegisterPrescriptionCommand(
        consultationId: widget.consultationId,
        generalInstruction: _generalInstruction.text,
        medications: [for (final m in _medications) m.build()],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClinicalFormSheet(
      title: 'Emitir receta',
      subtitle: 'Se emite con todos sus medicamentos y no se modifica después',
      submitLabel: 'Emitir receta',
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, m) in _medications.indexed) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Medicamento ${index + 1}',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  if (_medications.length > 1)
                    IconButton(
                      key: Key('prescription.remove.$index'),
                      tooltip: 'Quitar medicamento',
                      onPressed: () => _removeMedication(index),
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClinicalTextField(
                fieldKey: Key('prescription.name.$index'),
                label: 'Medicamento',
                hintText: 'Ej.: Amoxicilina',
                controller: m.name,
                maxLength: ClinicalFieldLimits.medicationName,
                requiredMessage: 'Escribe el medicamento.',
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClinicalTextField(
                      fieldKey: Key('prescription.dosage.$index'),
                      label: 'Dosis',
                      hintText: '250 mg',
                      controller: m.dosage,
                      maxLength: ClinicalFieldLimits.medicationDosage,
                      requiredMessage: 'Indica la dosis.',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClinicalTextField(
                      fieldKey: Key('prescription.frequency.$index'),
                      label: 'Frecuencia',
                      hintText: 'Cada 12 h',
                      controller: m.frequency,
                      maxLength: ClinicalFieldLimits.medicationFrequency,
                      requiredMessage: 'Indica la frecuencia.',
                    ),
                  ),
                ],
              ),
              ClinicalTextField(
                fieldKey: Key('prescription.duration.$index'),
                label: 'Duración',
                hintText: 'Ej.: 7 días',
                controller: m.duration,
                maxLength: ClinicalFieldLimits.medicationDuration,
                requiredMessage: 'Indica la duración.',
              ),
              ClinicalTextField(
                fieldKey: Key('prescription.indication.$index'),
                label: 'Indicación',
                hintText: 'Ej.: dar con comida',
                controller: m.indication,
                maxLength: ClinicalFieldLimits.medicationIndication,
              ),
              const Divider(height: 24),
            ],
            if (_medications.length < ClinicalFieldLimits.maxMedications)
              ClinicalActionButton(
                key: const Key('prescription.addMedication'),
                label: 'Agregar otro medicamento',
                onPressed: _addMedication,
              ),
            const SizedBox(height: 12),
            ClinicalTextField(
              fieldKey: const Key('prescription.generalInstruction'),
              label: 'Instrucción general',
              hintText: 'Ej.: volver a control en 7 días',
              controller: _generalInstruction,
              maxLength: ClinicalFieldLimits.prescriptionInstruction,
              minLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}
