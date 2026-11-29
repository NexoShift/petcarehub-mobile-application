import 'package:petcare_mobile_application/profiles/domain/model/history_access_grant.dart';
import 'package:petcare_mobile_application/profiles/domain/repositories/history_access_repository.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';

/// Permisos de historial en memoria, con las reglas del backend.
class FakeHistoryAccessRepository implements HistoryAccessRepository {
  final Map<int, List<HistoryAccessGrant>> byPet = {};
  final List<String> calls = [];

  /// Clínicas donde cada mascota es paciente (solo a ellas se les da permiso).
  final Map<int, Set<int>> patientOf = {};
  int _nextId = 300;

  @override
  Future<List<HistoryAccessGrant>> getGrants(int petId) async => byPet[petId] ?? const [];

  @override
  Future<HistoryAccessGrant> grant({required int petId, required int clinicId, required int hours}) async {
    calls.add('grant:$clinicId:$hours');
    if (!(patientOf[petId] ?? const {}).contains(clinicId)) {
      throw const ApiError(status: 409, message: 'The pet is not a patient of this clinic');
    }
    final now = DateTime.now();
    final grant = HistoryAccessGrant(
      id: _nextId++,
      petId: petId,
      clinicId: clinicId,
      grantedAt: now,
      expiresAt: now.add(Duration(hours: hours)),
      status: HistoryAccessStatus.active,
    );
    byPet[petId] = [
      for (final g in byPet[petId] ?? const <HistoryAccessGrant>[])
        if (g.clinicId != clinicId) g,
      grant,
    ];
    return grant;
  }

  @override
  Future<HistoryAccessGrant> revoke({required int petId, required int grantId}) async {
    calls.add('revoke:$grantId');
    final current = byPet[petId]!.firstWhere((g) => g.id == grantId);
    final revoked = HistoryAccessGrant(
      id: current.id,
      petId: petId,
      clinicId: current.clinicId,
      grantedAt: current.grantedAt,
      expiresAt: current.expiresAt,
      revokedAt: DateTime.now(),
      status: HistoryAccessStatus.revoked,
    );
    byPet[petId] = [
      for (final g in byPet[petId]!)
        if (g.id == grantId) revoked else g,
    ];
    return revoked;
  }
}

HistoryAccessGrant activeGrant({int petId = 1, int clinicId = 5, int hours = 24}) {
  final now = DateTime.now();
  return HistoryAccessGrant(
    id: 99,
    petId: petId,
    clinicId: clinicId,
    grantedAt: now,
    expiresAt: now.add(Duration(hours: hours)),
    status: HistoryAccessStatus.active,
  );
}
