import 'dart:typed_data';

import 'package:material_ui/material_ui.dart' show Key, SizedBox, Widget;
import 'package:petcare_mobile_application/iam/domain/model/account_type.dart';
import 'package:petcare_mobile_application/iam/domain/model/account_type_required_exception.dart';
import 'package:petcare_mobile_application/iam/domain/model/user_session.dart';
import 'package:petcare_mobile_application/iam/domain/repositories/auth_repository.dart';
import 'package:petcare_mobile_application/iam/infrastructure/google/google_identity.dart';
import 'package:petcare_mobile_application/profiles/domain/model/clinic.dart';
import 'package:petcare_mobile_application/profiles/domain/model/person_sex.dart';
import 'package:petcare_mobile_application/profiles/domain/model/pet.dart';
import 'package:petcare_mobile_application/profiles/domain/model/pet_draft.dart';
import 'package:petcare_mobile_application/profiles/domain/model/pet_owner.dart';
import 'package:petcare_mobile_application/profiles/domain/model/pet_status.dart';
import 'package:petcare_mobile_application/profiles/domain/model/species.dart';
import 'package:petcare_mobile_application/profiles/domain/model/veterinarian.dart';
import 'package:petcare_mobile_application/profiles/domain/repositories/pets_repository.dart';
import 'package:petcare_mobile_application/profiles/domain/repositories/profiles_repository.dart';
import 'package:petcare_mobile_application/shared/domain/api_error.dart';
import 'package:petcare_mobile_application/shared/domain/picked_image.dart';
import 'package:petcare_mobile_application/shared/infrastructure/image_picker_service.dart';
import 'package:petcare_mobile_application/shared/infrastructure/live_camera.dart';

export 'ai_fakes.dart';
export 'clinical_fakes.dart';
export 'history_access_fakes.dart';
export 'medical_history_fakes.dart';
export 'subscriptions_fakes.dart';

UserSession ownerSession({int userId = 1, String token = 'jwt-owner'}) => UserSession(
      userId: userId,
      accountId: 10,
      accountType: AccountType.petOwner,
      email: 'roberto@example.com',
      roles: const ['ROLE_PET_OWNER'],
      mustChangePassword: false,
      token: token,
    );

UserSession clinicAdminSession() => const UserSession(
      userId: 2,
      accountId: 20,
      accountType: AccountType.clinic,
      email: 'admin@vetsur.pe',
      roles: ['ROLE_CLINIC_ADMIN', 'ROLE_VETERINARIAN'],
      mustChangePassword: false,
      token: 'jwt-clinic',
    );

UserSession clinicMemberSession({bool mustChangePassword = false}) => UserSession(
      userId: 3,
      accountId: 20,
      accountType: AccountType.clinic,
      email: 'vet@vetsur.pe',
      roles: const ['ROLE_VETERINARIAN'],
      mustChangePassword: mustChangePassword,
      token: 'jwt-vet',
    );

const roberto = PetOwner(
  id: 1,
  userId: 1,
  firstName: 'Roberto',
  lastName: 'García',
  email: 'roberto@example.com',
  phoneNumber: '+51987654321',
  sex: PersonSex.male,
);

const vetSur = Clinic(id: 5, accountId: 20, name: 'Clínica VetSur', address: 'Av. José Pardo 840');

const drMendoza = Veterinarian(
  id: 7,
  userId: 3,
  clinicId: 5,
  firstName: 'Francisco',
  lastName: 'Mendoza',
  email: 'vet@vetsur.pe',
  licenseNumber: '9841',
);

Pet pet({
  int id = 1,
  int ownerId = 1,
  String name = 'Max',
  Species species = Species.dog,
  String code = 'PET-ABCDEFGH',
  PetStatus status = PetStatus.active,
}) =>
    Pet(
      id: id,
      ownerId: ownerId,
      petCode: code,
      name: name,
      species: species,
      breed: species == Species.dog ? 'Golden Retriever' : null,
      birthDate: DateTime(2023, 1, 15),
      status: status,
    );

PickedImage fakeImage({String mimeType = 'image/jpeg', int size = 10}) => PickedImage(
      bytes: Uint8List(size),
      fileName: 'foto.jpg',
      mimeType: mimeType,
    );

/// IAM en memoria: cuentas registradas por correo.
class FakeAuthRepository implements AuthRepository {
  final Map<String, ({String password, UserSession session})> accounts = {};
  final List<String> recoveryRequests = [];
  ApiError? nextError;
  int _nextUserId = 100;

  void addAccount(String password, UserSession session) =>
      accounts[session.email] = (password: password, session: session);

  void _throwIfQueued() {
    final error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required AccountType accountType,
  }) async {
    _throwIfQueued();
    if (accounts.containsKey(email)) {
      throw const ApiError(status: 409, message: 'Email already registered');
    }
    final id = _nextUserId++;
    addAccount(
      password,
      UserSession(
        userId: id,
        accountId: id,
        accountType: accountType,
        email: email,
        roles: accountType == AccountType.petOwner
            ? const ['ROLE_PET_OWNER']
            : const ['ROLE_CLINIC_ADMIN', 'ROLE_VETERINARIAN'],
        mustChangePassword: false,
        token: 'jwt-$id',
      ),
    );
  }

  @override
  Future<UserSession> signIn({required String email, required String password}) async {
    _throwIfQueued();
    final account = accounts[email];
    if (account == null || account.password != password) {
      throw const ApiError(status: 401, message: 'Invalid credentials');
    }
    return account.session;
  }

  /// idToken de Google → correo de esa cuenta de Google.
  final Map<String, String> googleTokens = {};
  final List<AccountType?> googleAccountTypes = [];

  @override
  Future<UserSession> signInWithGoogle({required String idToken, AccountType? accountType}) async {
    _throwIfQueued();
    googleAccountTypes.add(accountType);
    final email = googleTokens[idToken];
    if (email == null) throw const ApiError(status: 401, message: 'Invalid Google sign-in: bad token');
    final existing = accounts[email];
    if (existing != null) return existing.session;
    if (accountType == null) throw const AccountTypeRequiredException();
    await signUp(email: email, password: 'google', accountType: accountType);
    return accounts[email]!.session;
  }

  @override
  Future<void> requestPasswordRecovery(String email) async {
    _throwIfQueued();
    recoveryRequests.add(email);
  }

  @override
  Future<void> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    _throwIfQueued();
    final entry = accounts.entries.firstWhere((e) => e.value.session.userId == userId);
    if (entry.value.password != currentPassword) {
      throw const ApiError(status: 400, message: 'Current password is incorrect');
    }
    accounts[entry.key] = (
      password: newPassword,
      session: entry.value.session.withPasswordChanged(),
    );
  }

  @override
  Future<UserSession> restore(String token) async {
    _throwIfQueued();
    for (final account in accounts.values) {
      if (account.session.token == token) return account.session;
    }
    throw const ApiError(status: 401, message: 'Invalid token');
  }
}

/// Profiles en memoria.
class FakeProfilesRepository implements ProfilesRepository {
  final Map<int, PetOwner> petOwnersByUserId = {};
  final Map<int, Clinic> clinicsByAccountId = {};
  final Map<int, Veterinarian> vetsByUserId = {};
  PersonSex? lastSex;
  ApiError? nextError;
  int imageUploads = 0;

  void _throwIfQueued() {
    final error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
  }

  @override
  Future<PetOwner?> findPetOwnerByUserId(int userId) async => petOwnersByUserId[userId];

  /// Dueños que el veterinario puede consultar por id (tarjetas de paciente).
  @override
  Future<PetOwner> getPetOwner(int petOwnerId) async {
    _throwIfQueued();
    return petOwnersByUserId.values.where((o) => o.id == petOwnerId).firstOrNull ??
        (throw const ApiError(status: 404, message: 'Pet owner not found'));
  }

  @override
  Future<PetOwner> createPetOwner({
    required int userId,
    required String email,
    required String firstName,
    required String lastName,
    String? phoneNumber,
    PersonSex? sex,
  }) async {
    _throwIfQueued();
    lastSex = sex;
    return petOwnersByUserId[userId] = PetOwner(
      id: petOwnersByUserId.length + 1,
      userId: userId,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phoneNumber: phoneNumber,
      sex: sex,
    );
  }

  @override
  Future<PetOwner> updatePetOwner({
    required int petOwnerId,
    required String firstName,
    required String lastName,
    String? phoneNumber,
    PersonSex? sex,
  }) async {
    _throwIfQueued();
    final current = petOwnersByUserId.values.firstWhere((o) => o.id == petOwnerId);
    return petOwnersByUserId[current.userId] = PetOwner(
      id: current.id,
      userId: current.userId,
      firstName: firstName,
      lastName: lastName,
      email: current.email,
      phoneNumber: phoneNumber,
      sex: sex,
      profileImageUrl: current.profileImageUrl,
    );
  }

  @override
  Future<PetOwner> updatePetOwnerImage({required int petOwnerId, required PickedImage image}) async {
    _throwIfQueued();
    imageUploads++;
    return petOwnersByUserId.values.firstWhere((o) => o.id == petOwnerId);
  }

  @override
  Future<Clinic?> findClinicByAccountId(int accountId) async => clinicsByAccountId[accountId];

  @override
  Future<Clinic> createClinic({
    required int accountId,
    required String name,
    String? ruc,
    String? address,
    String? phoneNumber,
  }) async =>
      clinicsByAccountId[accountId] = Clinic(id: 1, accountId: accountId, name: name);

  @override
  Future<Clinic> getClinic(int clinicId) async =>
      clinicsByAccountId.values.firstWhere((c) => c.id == clinicId);

  @override
  Future<Veterinarian?> findVeterinarianByUserId(int userId) async => vetsByUserId[userId];
}

/// Mascotas y pacientes en memoria.
class FakePetsRepository implements PetsRepository {
  final Map<int, Pet> pets = {};
  final Map<int, List<int>> patientsByClinic = {};
  final Map<int, List<Clinic>> clinicsByPet = {};
  final List<({int petId, bool withImage})> created = [];
  ApiError? nextError;
  int _nextId = 50;

  void _throwIfQueued() {
    final error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
  }

  void add(Pet value) => pets[value.id] = value;

  @override
  Future<List<Pet>> getPetsByOwner(int petOwnerId) async {
    _throwIfQueued();
    return pets.values.where((p) => p.ownerId == petOwnerId).toList();
  }

  @override
  Future<Pet> getPet(int petId) async {
    _throwIfQueued();
    final value = pets[petId];
    if (value == null) throw const ApiError(status: 404, message: 'Pet not found');
    return value;
  }

  @override
  Future<Pet> createPet({required int ownerId, required PetDraft draft, PickedImage? image}) async {
    _throwIfQueued();
    final id = _nextId++;
    created.add((petId: id, withImage: image != null));
    return pets[id] = Pet(
      id: id,
      ownerId: ownerId,
      petCode: 'PET-NEW${id}XYZ'.substring(0, 12),
      name: draft.name,
      species: draft.species,
      breed: draft.breed,
      birthDate: draft.birthDate,
      sex: draft.sex,
    );
  }

  /// Mascotas archivadas en memoria (el backend 2.1.0 las marca ARCHIVED).
  @override
  Future<Pet> archivePet(int petId) async {
    _throwIfQueued();
    return pets[petId] = _withStatus(pets[petId]!, PetStatus.archived);
  }

  @override
  Future<Pet> restorePet(int petId) async {
    _throwIfQueued();
    return pets[petId] = _withStatus(pets[petId]!, PetStatus.active);
  }

  static Pet _withStatus(Pet p, PetStatus status) => Pet(
        id: p.id,
        ownerId: p.ownerId,
        petCode: p.petCode,
        name: p.name,
        species: p.species,
        breed: p.breed,
        birthDate: p.birthDate,
        sex: p.sex,
        profileImageUrl: p.profileImageUrl,
        status: status,
        archivedAt: status == PetStatus.archived ? DateTime(2026, 11, 27) : null,
      );

  @override
  Future<Pet> updatePet({required int petId, required PetDraft draft}) async {
    _throwIfQueued();
    final current = pets[petId]!;
    return pets[petId] = Pet(
      id: petId,
      ownerId: current.ownerId,
      petCode: current.petCode,
      name: draft.name,
      species: draft.species,
      breed: draft.breed,
      birthDate: draft.birthDate,
      sex: draft.sex,
    );
  }

  @override
  Future<Pet> updatePetImage({required int petId, required PickedImage image}) async => pets[petId]!;

  @override
  Future<List<Clinic>> getPetClinics(int petId) async => clinicsByPet[petId] ?? const [];

  @override
  Future<List<Pet>> getClinicPatients(int clinicId) async {
    _throwIfQueued();
    return [for (final id in patientsByClinic[clinicId] ?? const <int>[]) pets[id]!];
  }

  @override
  Future<Pet?> findPetByCode(String petCode) async =>
      pets.values.where((p) => p.petCode == petCode).firstOrNull;

  @override
  Future<void> registerClinicPatient({
    required int clinicId,
    required int petId,
    required String petCode,
  }) async {
    _throwIfQueued();
    if (pets[petId]?.petCode != petCode) {
      throw const ApiError(status: 403, message: 'The pet code does not match');
    }
    final list = patientsByClinic.putIfAbsent(clinicId, () => []);
    if (list.contains(petId)) throw const ApiError(status: 409, message: 'Already a patient');
    list.add(petId);
  }
}

class FakeImagePicker implements ImagePickerService {
  PickedImage? next;

  @override
  Future<PickedImage?> pick(ImageSourceOption source) async => next;
}

/// Cámara en memoria: [photo] es lo que "captura"; [unavailable] simula que no
/// hay cámara o que el usuario negó el permiso.
class FakeLiveCamera implements LiveCamera {
  FakeLiveCamera({this.photo, this.unavailable = false, this.permissionDenied = false, this.cameras = 2});

  PickedImage? photo;
  bool unavailable;
  bool permissionDenied;
  int cameras;
  int starts = 0;
  int captures = 0;
  int switches = 0;
  bool disposed = false;

  @override
  bool get canSwitch => cameras > 1;

  @override
  Future<void> start() async {
    starts++;
    disposed = false;
    if (unavailable) throw CameraUnavailableException(permissionDenied: permissionDenied);
  }

  @override
  Widget buildPreview() => const SizedBox.expand(key: Key('fakeCamera.preview'));

  @override
  Future<PickedImage> capture() async {
    captures++;
    final image = photo;
    if (image == null) throw const CameraUnavailableException();
    return image;
  }

  @override
  Future<void> switchCamera() async => switches++;

  @override
  Future<void> dispose() async => disposed = true;
}

/// Google en memoria: [nextToken] es lo que "elige" el usuario (null = cancela).
class FakeGoogleIdentity implements GoogleIdentity {
  FakeGoogleIdentity({this.nextToken});

  String? nextToken;
  int signOuts = 0;

  @override
  bool get isConfigured => true;

  @override
  bool get usesWebButton => false;

  @override
  Future<String?> signIn() async => nextToken;

  @override
  Stream<String> get webIdTokens => const Stream.empty();

  @override
  Widget webButton() => const SizedBox.shrink();

  @override
  Future<void> signOut() async => signOuts++;
}
