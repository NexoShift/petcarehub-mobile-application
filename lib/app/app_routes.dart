/// Rutas de la app en un solo lugar (evita strings sueltos en las vistas).
class AppRoutes {
  const AppRoutes._();

  static const boot = '/boot';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const changePassword = '/change-password';
  static const completePetOwner = '/complete-profile/pet-owner';
  static const completeClinic = '/complete-profile/clinic';

  // Pestañas de la barra inferior.
  static const home = '/home';
  static const pets = '/pets';
  static const consultations = '/consultations';

  /// Dueño: chat con el asistente IA (elige la mascota arriba).
  static const assistant = '/assistant';

  /// Dueño y admin de clínica: la pestaña "Mi plan".
  static const myPlan = '/my-plan';

  /// Veterinario y clínica: directorio de pacientes.
  static const patients = '/patients';

  /// Veterinario: análisis visual con IA (elige el paciente).
  static const vision = '/vision';

  /// Se abre desde el avatar de arriba a la derecha (ya no es una pestaña).
  static const profile = '/profile';
  static const editProfile = '/profile/edit';

  // Pantallas completas (sin barra inferior).
  static const newPet = '/pets/new';
  static String pet(int petId) => '/pets/$petId';
  static String editPet(int petId) => '/pets/$petId/edit';
  static String patient(int petId) => '/patients/$petId';
  static String clinicalExam(int examId) => '/clinical-exams/$examId';

  /// Subscriptions: plan y pago (dueño y admin de clínica).
  static const plans = '/plans';

  // Clinical Attention: el dueño solo lee; el veterinario registra.
  static String petHistory(int petId) => '/pets/$petId/history';
  static String petConsultation(int petId, int consultationId) =>
      '/pets/$petId/consultations/$consultationId';
  static String patientHistory(int petId) => '/patients/$petId/history';

  static String petTreatments(int petId) => '/pets/$petId/treatments';

  // AI Assistance: chat del dueño sobre su mascota.
  static String petAssistant(int petId, {int? consultationId}) => consultationId == null
      ? '/pets/$petId/assistant'
      : '/pets/$petId/assistant?consultationId=$consultationId';

  // AI Assistance: análisis de imagen (dueño: piel; veterinario: piel y radiografía).
  static String petVision(int petId) => '/pets/$petId/vision';
  static String patientVision(int petId, {int? consultationId}) => consultationId == null
      ? '/patients/$petId/vision'
      : '/patients/$petId/vision?consultationId=$consultationId';

  // Medical History: alergias, vacunas y línea de tiempo.
  static String petMedicalHistory(int petId) => '/pets/$petId/medical-history';
  static String patientMedicalHistory(int petId) => '/patients/$petId/medical-history';
  static String consultation(int consultationId) => '/consultations/$consultationId';
  static String newConsultation({int? petId}) =>
      petId == null ? '/consultations/new' : '/consultations/new?petId=$petId';

  /// Pantallas que se ven sin sesión.
  static const public = {welcome, signIn, signUp};

  /// Paso 2 del onboarding.
  static const onboarding = {completePetOwner, completeClinic};
}
