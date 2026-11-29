/// Estado del permiso (HistoryAccessStatus del backend; se calcula por fechas).
enum HistoryAccessStatus {
  active('ACTIVE'),
  expired('EXPIRED'),
  revoked('REVOKED');

  const HistoryAccessStatus(this.apiValue);

  final String apiValue;

  static HistoryAccessStatus fromApi(String? value) =>
      HistoryAccessStatus.values.where((s) => s.apiValue == value).firstOrNull ??
      HistoryAccessStatus.expired;
}

/// Permiso temporal del dueño para que una clínica vea el historial completo
/// de la mascota (también lo que registraron otras clínicas). Dura de 1 a 72 h
/// y el dueño puede revocarlo en cualquier momento. Solo se da desde la app.
class HistoryAccessGrant {
  const HistoryAccessGrant({
    required this.id,
    required this.petId,
    required this.clinicId,
    required this.grantedAt,
    required this.expiresAt,
    required this.status,
    this.revokedAt,
  });

  static const minHours = 1;
  static const maxHours = 72;

  /// Opciones que ofrece la app al dueño.
  static const hourOptions = [1, 4, 12, 24, 48, 72];

  final int id;
  final int petId;
  final int clinicId;
  final DateTime grantedAt;
  final DateTime expiresAt;
  final DateTime? revokedAt;
  final HistoryAccessStatus status;

  /// Activo según el backend y aún no vencido en el reloj del teléfono.
  bool isActiveAt(DateTime now) => status == HistoryAccessStatus.active && expiresAt.isAfter(now);

  bool get isActive => isActiveAt(DateTime.now());
}
