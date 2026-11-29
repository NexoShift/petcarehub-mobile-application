import '../model/history_access_grant.dart';

/// Puerto de los permisos de acceso al historial (/pets/{id}/history-access-grants).
abstract interface class HistoryAccessRepository {
  /// Dueño: todos los permisos de la mascota. Veterinario: los de su clínica.
  Future<List<HistoryAccessGrant>> getGrants(int petId);

  /// Solo el dueño. Darlo otra vez a la misma clínica reinicia el periodo.
  Future<HistoryAccessGrant> grant({required int petId, required int clinicId, required int hours});

  /// Solo el dueño: termina el permiso antes de que venza.
  Future<HistoryAccessGrant> revoke({required int petId, required int grantId});
}
