import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/widgets/labeled_field.dart';
import '../../application/medical_history_store.dart';
import '../../domain/model/allergy.dart';
import '../../domain/model/commands/medical_history_validation.dart';
import '../../domain/model/commands/record_allergy_command.dart';
import '../../domain/model/medical_history_field_limits.dart';
import 'history_form_sheet.dart';

/// Registrar una alergia (dueño o veterinario).
class AllergyFormSheet extends StatefulWidget {
  const AllergyFormSheet({super.key, required this.petId});

  final int petId;

  @override
  State<AllergyFormSheet> createState() => _AllergyFormSheetState();
}

class _AllergyFormSheetState extends State<AllergyFormSheet> {
  final _allergen = TextEditingController();
  final _reaction = TextEditingController();
  final _notes = TextEditingController();
  AllergySeverity? _severity;

  @override
  void dispose() {
    _allergen.dispose();
    _reaction.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() {
    final severity = _severity;
    if (severity == null) {
      throw const MedicalHistoryValidationException('Elige la gravedad de la alergia.');
    }
    return context.read<MedicalHistoryStore>().recordAllergy(
      RecordAllergyCommand(
        petId: widget.petId,
        allergen: _allergen.text,
        severity: severity,
        reaction: _reaction.text,
        notes: _notes.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HistoryFormSheet(
      title: 'Agregar alergia',
      submitLabel: 'Guardar alergia',
      onSubmit: () async => _submit(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(
            label: 'Alérgeno *',
            child: TextField(
              key: const Key('allergy.allergen'),
              controller: _allergen,
              maxLength: MedicalHistoryFieldLimits.allergen,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Ej.: pollo, penicilina, pulgas'),
            ),
          ),
          LabeledField(
            label: 'Gravedad *',
            child: Wrap(
              spacing: 8,
              children: [
                for (final severity in AllergySeverity.values)
                  ChoiceChip(
                    key: Key('allergy.severity.${severity.name}'),
                    label: Text(severity.label),
                    selected: _severity == severity,
                    onSelected: (_) => setState(() => _severity = severity),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LabeledField(
            label: 'Reacción',
            hint: 'Opcional',
            child: TextField(
              key: const Key('allergy.reaction'),
              controller: _reaction,
              maxLength: MedicalHistoryFieldLimits.reaction,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Ej.: picazón y enrojecimiento'),
            ),
          ),
          LabeledField(
            label: 'Notas',
            hint: 'Opcional',
            child: TextField(
              key: const Key('allergy.notes'),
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
