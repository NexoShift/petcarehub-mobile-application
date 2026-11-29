import 'package:flutter/foundation.dart';

import '../../shared/domain/api_error.dart';
import '../domain/model/commands/record_allergy_command.dart';
import '../domain/model/commands/record_vaccination_command.dart';
import '../domain/model/medical_history.dart';
import '../domain/repositories/medical_history_repository.dart';

/// Historias médicas cargadas, por mascota.
class MedicalHistoryStore extends ChangeNotifier {
  MedicalHistoryStore({required this._repository});

  final MedicalHistoryRepository _repository;

  final Map<int, MedicalHistory> _byPet = {};
  final Map<int, ApiError> _errors = {};
  final Set<int> _loading = {};
  bool _saving = false;

  MedicalHistory? historyOf(int petId) => _byPet[petId];
  ApiError? errorOf(int petId) => _errors[petId];
  bool isLoading(int petId) => _loading.contains(petId);
  bool get isSaving => _saving;

  Future<void> load(int petId, {bool force = false}) async {
    if (_loading.contains(petId) || (!force && _byPet.containsKey(petId))) return;
    _loading.add(petId);
    _errors.remove(petId);
    notifyListeners();
    try {
      _byPet[petId] = await _repository.getHistory(petId);
    } on ApiError catch (error) {
      _errors[petId] = error;
    } finally {
      _loading.remove(petId);
      notifyListeners();
    }
  }

  Future<void> recordAllergy(RecordAllergyCommand command) =>
      _save(command.petId, () => _repository.recordAllergy(command));

  Future<void> recordVaccination(RecordVaccinationCommand command) =>
      _save(command.petId, () => _repository.recordVaccination(command));

  /// Lanza el [ApiError] para que el formulario lo muestre sin cerrarse.
  Future<void> _save(int petId, Future<MedicalHistory> Function() action) async {
    _saving = true;
    notifyListeners();
    try {
      _byPet[petId] = await action();
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  void clear() {
    _byPet.clear();
    _errors.clear();
    _loading.clear();
    _saving = false;
    notifyListeners();
  }
}
