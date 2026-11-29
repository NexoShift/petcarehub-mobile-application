import '../value_objects/clinical_field_limits.dart';
import 'command_validation.dart';

/// Un medicamento de la receta, ya validado.
class MedicationItem {
  MedicationItem({
    required String name,
    required String dosage,
    required String frequency,
    required String duration,
    String? indication,
  }) : name = CommandValidation.requireText(name, ClinicalFieldLimits.medicationName),
       dosage = CommandValidation.requireText(dosage, ClinicalFieldLimits.medicationDosage),
       frequency = CommandValidation.requireText(frequency, ClinicalFieldLimits.medicationFrequency),
       duration = CommandValidation.requireText(duration, ClinicalFieldLimits.medicationDuration),
       indication = CommandValidation.optionalText(indication, ClinicalFieldLimits.medicationIndication);

  final String name;
  final String dosage;
  final String frequency;
  final String duration;
  final String? indication;
}

/// Emite una receta con todos sus medicamentos (de 1 a 15).
class RegisterPrescriptionCommand {
  RegisterPrescriptionCommand({
    required int consultationId,
    required List<MedicationItem> medications,
    String? generalInstruction,
  }) : consultationId = CommandValidation.requireId(consultationId),
       medications = CommandValidation.requireItems(medications, ClinicalFieldLimits.maxMedications),
       generalInstruction = CommandValidation.optionalText(
         generalInstruction,
         ClinicalFieldLimits.prescriptionInstruction,
       );

  final int consultationId;
  final List<MedicationItem> medications;
  final String? generalInstruction;
}
