/// Longitudes que acepta la API (espejo de MedicalHistoryFieldLimits del backend).
abstract final class MedicalHistoryFieldLimits {
  static const allergen = 150;
  static const reaction = 500;
  static const notes = 1000;
  static const vaccineName = 150;
  static const batchNumber = 50;
  static const maxDoseNumber = 20;
}
