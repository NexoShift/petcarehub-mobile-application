/// Estado de la mascota (PetStatus del backend 2.1.0).
///
/// Archivar no borra nada: la historia se conserva y la mascota deja de
/// contar para el límite del plan. Mientras está archivada no se edita, no se
/// registra como paciente y no se le abren consultas.
enum PetStatus {
  active('ACTIVE'),
  archived('ARCHIVED');

  const PetStatus(this.apiValue);

  final String apiValue;

  /// Las mascotas creadas antes de 2.1.0 llegan sin estado: son activas.
  static PetStatus fromApi(String? value) =>
      value == archived.apiValue ? archived : active;
}
