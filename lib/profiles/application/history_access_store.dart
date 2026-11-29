import 'package:flutter/foundation.dart';

import '../../shared/domain/api_error.dart';
import '../domain/model/history_access_grant.dart';
import '../domain/repositories/history_access_repository.dart';

/// Permisos de historial por mascota.
class HistoryAccessStore extends ChangeNotifier {
  HistoryAccessStore({required this._repository, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final HistoryAccessRepository _repository;
  final DateTime Function() _clock;

  final Map<int, List<HistoryAccessGrant>> _byPet = {};
  final Map<int, ApiError> _errors = {};
  int? _busyClinicId;

  List<HistoryAccessGrant>? grantsOf(int petId) => _byPet[petId];
  ApiError? errorOf(int petId) => _errors[petId];

  /// Clínica cuyo permiso se está dando o revocando (para el spinner).
  int? get busyClinicId => _busyClinicId;

  /// Permiso vigente de [clinicId] sobre la mascota, o null.
  HistoryAccessGrant? activeGrant({required int petId, required int clinicId}) =>
      _byPet[petId]
          ?.where((g) => g.clinicId == clinicId && g.isActiveAt(_clock()))
          .firstOrNull;

  Future<void> load(int petId) async {
    _errors.remove(petId);
    try {
      _byPet[petId] = await _repository.getGrants(petId);
    } on ApiError catch (error) {
      _errors[petId] = error;
    }
    notifyListeners();
  }

  Future<HistoryAccessGrant> grant({
    required int petId,
    required int clinicId,
    required int hours,
  }) =>
      _run(clinicId, () => _repository.grant(petId: petId, clinicId: clinicId, hours: hours));

  Future<HistoryAccessGrant> revoke({required int petId, required HistoryAccessGrant grant}) =>
      _run(grant.clinicId, () => _repository.revoke(petId: petId, grantId: grant.id));

  Future<HistoryAccessGrant> _run(int clinicId, Future<HistoryAccessGrant> Function() action) async {
    _busyClinicId = clinicId;
    notifyListeners();
    try {
      final saved = await action();
      final current = _byPet[saved.petId] ?? const [];
      _byPet[saved.petId] = [
        for (final g in current)
          if (g.id != saved.id) g,
        saved,
      ];
      return saved;
    } finally {
      _busyClinicId = null;
      notifyListeners();
    }
  }

  void clear() {
    _byPet.clear();
    _errors.clear();
    _busyClinicId = null;
    notifyListeners();
  }
}
