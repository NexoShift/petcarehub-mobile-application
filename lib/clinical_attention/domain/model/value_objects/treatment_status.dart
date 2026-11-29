/// Estado de un tratamiento (TreatmentStatus del backend).
enum TreatmentStatus {
  active('ACTIVE', 'Activo'),
  completed('COMPLETED', 'Finalizado'),
  suspended('SUSPENDED', 'Suspendido');

  const TreatmentStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static TreatmentStatus fromApi(String? value) =>
      TreatmentStatus.values.where((s) => s.apiValue == value).firstOrNull ?? TreatmentStatus.active;
}
