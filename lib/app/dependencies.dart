import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../ai_assistance/application/owner_assistant_store.dart';
import '../ai_assistance/application/vision_analysis_store.dart';
import '../ai_assistance/domain/repositories/ai_assistance_repository.dart';
import '../ai_assistance/infrastructure/ai_assistance_api.dart';
import '../clinical_attention/application/consultation_workspace_store.dart';
import '../clinical_attention/application/consultations_store.dart';
import '../clinical_attention/application/outbound_services/external_profiles_service.dart';
import '../clinical_attention/application/patient_directory_store.dart';
import '../clinical_attention/domain/repositories/consultations_repository.dart';
import '../clinical_attention/infrastructure/acl/profiles_acl_service.dart';
import '../clinical_attention/infrastructure/consultations_api.dart';
import '../clinical_exams/application/clinical_exams_store.dart';
import '../clinical_exams/domain/repositories/clinical_exams_repository.dart';
import '../clinical_exams/infrastructure/clinical_exams_api.dart';
import '../iam/application/iam_store.dart';
import '../iam/domain/repositories/auth_repository.dart';
import '../iam/infrastructure/auth_api.dart';
import '../iam/infrastructure/google/google_identity.dart';
import '../iam/infrastructure/session_storage.dart';
import '../medical_history/application/medical_history_store.dart';
import '../medical_history/domain/repositories/medical_history_repository.dart';
import '../medical_history/infrastructure/medical_history_api.dart';
import '../profiles/application/clinic_patients_store.dart';
import '../profiles/application/history_access_store.dart';
import '../profiles/application/pet_owner_contacts_store.dart';
import '../profiles/application/pets_store.dart';
import '../profiles/application/profiles_store.dart';
import '../profiles/domain/repositories/history_access_repository.dart';
import '../profiles/domain/repositories/pets_repository.dart';
import '../profiles/domain/repositories/profiles_repository.dart';
import '../profiles/infrastructure/history_access_api.dart';
import '../profiles/infrastructure/pets_api.dart';
import '../profiles/infrastructure/profiles_api.dart';
import '../shared/infrastructure/api_client.dart';
import '../shared/infrastructure/image_picker_service.dart';
import '../shared/infrastructure/live_camera.dart';
import '../shared/infrastructure/link_launcher.dart';
import '../subscriptions/application/subscription_store.dart';
import '../subscriptions/domain/repositories/subscriptions_repository.dart';
import '../subscriptions/infrastructure/subscriptions_api.dart';
import 'app.dart';
import 'app_router.dart';

/// Composition root: aquí, y solo aquí, se crean las implementaciones
/// concretas (http, *Api, image_picker) y se conectan con los stores.
///
/// Los tests llaman a [buildApp] con repositorios falsos.
Widget buildApp({
  SessionStorage? storage,
  AuthRepository? authRepository,
  ProfilesRepository? profilesRepository,
  PetsRepository? petsRepository,
  ConsultationsRepository? consultationsRepository,
  ExternalProfilesService? externalProfilesService,
  ClinicalExamsRepository? clinicalExamsRepository,
  MedicalHistoryRepository? medicalHistoryRepository,
  AiAssistanceRepository? aiAssistanceRepository,
  HistoryAccessRepository? historyAccessRepository,
  SubscriptionsRepository? subscriptionsRepository,
  LinkLauncher? linkLauncher,
  GoogleIdentity? googleIdentity,
  ImagePickerService? imagePicker,
  LiveCameraFactory? liveCamera,
  bool useGoogleFonts = true,
}) {
  final sessionStorage = storage ?? SessionStorage();
  final apiClient = ApiClient(httpClient: http.Client(), tokenProvider: sessionStorage);

  final iamStore = IamStore(
    repository: authRepository ?? AuthApi(apiClient),
    storage: sessionStorage,
  );
  final profilesRepo = profilesRepository ?? ProfilesApi(apiClient);
  final profilesStore = ProfilesStore(repository: profilesRepo, iamStore: iamStore);
  final petsRepo = petsRepository ?? PetsApi(apiClient);
  final petsStore = PetsStore(repository: petsRepo);
  final patientsStore = ClinicPatientsStore(repository: petsRepo);
  final ownerContactsStore = PetOwnerContactsStore(repository: profilesRepo);
  final consultationsRepo = consultationsRepository ?? ConsultationsApi(apiClient);
  final consultationsStore = ConsultationsStore(repository: consultationsRepo);
  final workspaceStore = ConsultationWorkspaceStore(
    repository: consultationsRepo,
    consultations: consultationsStore,
  );
  final directoryStore = PatientDirectoryStore(
    profiles:
        externalProfilesService ??
        ProfilesAclService(pets: petsRepo, profiles: profilesRepo, client: apiClient),
  );
  final clinicalExamsStore = ClinicalExamsStore(
    repository: clinicalExamsRepository ?? ClinicalExamsApi(apiClient),
  );

  final historyAccessStore = HistoryAccessStore(
    repository: historyAccessRepository ?? HistoryAccessApi(apiClient),
  );
  final aiRepo = aiAssistanceRepository ?? AiAssistanceApi(apiClient);
  final ownerAssistantStore = OwnerAssistantStore(repository: aiRepo);
  final visionAnalysisStore = VisionAnalysisStore(repository: aiRepo);
  final medicalHistoryStore = MedicalHistoryStore(
    repository: medicalHistoryRepository ?? MedicalHistoryApi(apiClient),
  );
  final launcher = linkLauncher ?? const UrlLinkLauncher();
  final subscriptionStore = SubscriptionStore(
    repository: subscriptionsRepository ?? SubscriptionsApi(apiClient),
    launcher: launcher,
  );

  // Al cerrar sesión no deben quedar datos del usuario anterior en memoria.
  iamStore.addListener(() {
    if (!iamStore.isAuthenticated) {
      petsStore.clear();
      patientsStore.clear();
      ownerContactsStore.clear();
      consultationsStore.clear();
      workspaceStore.clear();
      directoryStore.clear();
      clinicalExamsStore.clear();
      subscriptionStore.clear();
      medicalHistoryStore.clear();
      historyAccessStore.clear();
      ownerAssistantStore.clear();
      visionAnalysisStore.clear();
    }
  });

  final google = googleIdentity ?? GoogleSignInIdentity();
  iamStore.addListener(() {
    if (!iamStore.isAuthenticated) google.signOut();
  });

  final GoRouter router = createRouter(iam: iamStore, profiles: profilesStore);

  return MultiProvider(
    providers: [
      Provider<GoogleIdentity>.value(value: google),
      // Enlaces externos (Stripe y llamar al dueño desde la tarjeta del paciente).
      Provider<LinkLauncher>.value(value: launcher),
      Provider<ImagePickerService>.value(value: imagePicker ?? DeviceImagePickerService()),
      // Cámara en vivo del análisis visual (una nueva por pantalla).
      Provider<LiveCameraFactory>.value(value: liveCamera ?? DeviceLiveCamera.new),
      ChangeNotifierProvider.value(value: iamStore),
      ChangeNotifierProvider.value(value: profilesStore),
      ChangeNotifierProvider.value(value: petsStore),
      ChangeNotifierProvider.value(value: patientsStore),
      ChangeNotifierProvider.value(value: ownerContactsStore),
      ChangeNotifierProvider.value(value: consultationsStore),
      ChangeNotifierProvider.value(value: workspaceStore),
      ChangeNotifierProvider.value(value: directoryStore),
      ChangeNotifierProvider.value(value: clinicalExamsStore),
      ChangeNotifierProvider.value(value: subscriptionStore),
      ChangeNotifierProvider.value(value: medicalHistoryStore),
      ChangeNotifierProvider.value(value: historyAccessStore),
      ChangeNotifierProvider.value(value: ownerAssistantStore),
      ChangeNotifierProvider.value(value: visionAnalysisStore),
    ],
    child: PetCareHubApp(router: router, useGoogleFonts: useGoogleFonts),
  );
}
