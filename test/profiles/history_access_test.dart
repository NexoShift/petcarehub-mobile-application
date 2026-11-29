import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/profiles/application/history_access_store.dart';
import 'package:petcare_mobile_application/profiles/domain/model/history_access_grant.dart';
import 'package:petcare_mobile_application/profiles/infrastructure/history_access_api.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/infrastructure/api_client.dart';

import '../support/history_access_fakes.dart';

void main() {
  group('API', () {
    late http.Request sent;
    HistoryAccessApi api(Object body) => HistoryAccessApi(
          ApiClient(
            baseUrl: 'http://api.test/api/v1',
            tokenProvider: InMemorySessionStorage(),
            httpClient: MockClient((request) async {
              sent = request;
              return http.Response(jsonEncode(body), 200);
            }),
          ),
        );

    const grantJson = {
      'id': 7,
      'petId': 1,
      'clinicId': 5,
      'grantedAt': '2026-11-27T15:00:00Z',
      'expiresAt': '2026-11-28T15:00:00Z',
      'revokedAt': null,
      'status': 'ACTIVE',
    };

    test('da, lista y revoca con el contrato del backend', () async {
      final granted = await api(grantJson).grant(petId: 1, clinicId: 5, hours: 24);
      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/pets/1/history-access-grants');
      expect(jsonDecode(sent.body), {'clinicId': 5, 'hours': 24});
      expect(granted.isActiveAt(DateTime.utc(2026, 11, 28, 10)), isTrue);
      expect(granted.isActiveAt(DateTime.utc(2026, 11, 28, 16)), isFalse);

      final list = await api([grantJson]).getGrants(1);
      expect(sent.method, 'GET');
      expect(list.single.clinicId, 5);

      final revoked = await api({...grantJson, 'status': 'REVOKED', 'revokedAt': '2026-11-27T16:00:00Z'})
          .revoke(petId: 1, grantId: 7);
      expect(sent.method, 'PUT');
      expect(sent.url.path, '/api/v1/pets/1/history-access-grants/7/revoke');
      expect(revoked.status, HistoryAccessStatus.revoked);
    });

    test('solo acepta de 1 a 72 horas', () {
      expect(() => api(grantJson).grant(petId: 1, clinicId: 5, hours: 0), throwsArgumentError);
      expect(() => api(grantJson).grant(petId: 1, clinicId: 5, hours: 73), throwsArgumentError);
    });
  });

  group('store', () {
    test('da el permiso, lo encuentra activo y al revocarlo deja de estarlo', () async {
      final repository = FakeHistoryAccessRepository()..patientOf[1] = {5};
      final store = HistoryAccessStore(repository: repository);
      await store.load(1);
      expect(store.activeGrant(petId: 1, clinicId: 5), isNull);

      await store.grant(petId: 1, clinicId: 5, hours: 4);
      final grant = store.activeGrant(petId: 1, clinicId: 5)!;
      expect(grant.expiresAt.difference(grant.grantedAt), const Duration(hours: 4));

      await store.revoke(petId: 1, grant: grant);
      expect(store.activeGrant(petId: 1, clinicId: 5), isNull);
      expect(store.busyClinicId, isNull);
    });

    test('una clínica donde no es paciente responde 409', () async {
      final store = HistoryAccessStore(repository: FakeHistoryAccessRepository());
      await expectLater(
        store.grant(petId: 1, clinicId: 8, hours: 1),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 409)),
      );
    });
  });
}
