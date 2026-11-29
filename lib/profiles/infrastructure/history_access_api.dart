import '../../shared/infrastructure/api_client.dart';
import '../domain/model/history_access_grant.dart';
import '../domain/repositories/history_access_repository.dart';

/// Adaptador HTTP de los permisos de historial.
class HistoryAccessApi implements HistoryAccessRepository {
  HistoryAccessApi(this._client);

  final ApiClient _client;

  String _path(int petId) => '/pets/$petId/history-access-grants';

  static HistoryAccessGrant fromJson(Map<String, dynamic> json) => HistoryAccessGrant(
        id: (json['id'] as num).toInt(),
        petId: (json['petId'] as num).toInt(),
        clinicId: (json['clinicId'] as num).toInt(),
        grantedAt: DateTime.parse(json['grantedAt'] as String),
        expiresAt: DateTime.parse(json['expiresAt'] as String),
        revokedAt: json['revokedAt'] == null ? null : DateTime.parse(json['revokedAt'] as String),
        status: HistoryAccessStatus.fromApi(json['status'] as String?),
      );

  @override
  Future<List<HistoryAccessGrant>> getGrants(int petId) async => [
        for (final item in (await _client.get(_path(petId)) as List? ?? const []))
          fromJson(item as Map<String, dynamic>),
      ];

  @override
  Future<HistoryAccessGrant> grant({
    required int petId,
    required int clinicId,
    required int hours,
  }) async {
    if (hours < HistoryAccessGrant.minHours || hours > HistoryAccessGrant.maxHours) {
      throw ArgumentError.value(hours, 'hours', 'entre 1 y 72');
    }
    final json = await _client.post(_path(petId), body: {'clinicId': clinicId, 'hours': hours});
    return fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<HistoryAccessGrant> revoke({required int petId, required int grantId}) async {
    final json = await _client.put('${_path(petId)}/$grantId/revoke');
    return fromJson(json as Map<String, dynamic>);
  }
}
