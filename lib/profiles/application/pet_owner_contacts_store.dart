import 'package:flutter/foundation.dart';

import '../../shared/domain/api_error.dart';
import '../domain/model/pet_owner.dart';
import '../domain/repositories/profiles_repository.dart';

/// Nombre y teléfono de los dueños de los pacientes, para las tarjetas del
/// directorio. Cada dueño se pide una sola vez.
class PetOwnerContactsStore extends ChangeNotifier {
  PetOwnerContactsStore({required this._repository});

  final ProfilesRepository _repository;

  final Map<int, PetOwner> _byId = {};
  final Set<int> _requested = {};
  int _generation = 0;

  PetOwner? ownerOf(int petOwnerId) => _byId[petOwnerId];

  /// Si falla, la tarjeta se muestra sin el contacto (no es un error de pantalla).
  Future<void> load(int petOwnerId) async {
    if (!_requested.add(petOwnerId)) return;
    final generation = _generation;
    try {
      final owner = await _repository.getPetOwner(petOwnerId);
      if (generation != _generation) return;
      _byId[petOwnerId] = owner;
      notifyListeners();
    } on ApiError {
      if (generation == _generation) _requested.remove(petOwnerId);
    }
  }

  void clear() {
    _generation++;
    _byId.clear();
    _requested.clear();
    notifyListeners();
  }
}
