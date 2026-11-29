# Changelog

All versions of the PetCare Hub mobile app. Format based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); semantic versioning.

## [1.4.0] - 2026-11-29

### Added
- App icon featuring the PetCare Hub logo (including adaptive icons for Android, as well as versions for iOS and web) and a splash screen with the logo (supported on Android 12 and higher).
- A dedicated "Edit Profile" screen: users can update their photo and personal information here, returning to the "My Profile" screen upon saving.

### Changed
- The "My Profile" screen now displays information in an organized, read-only format—including photo, name, email, role, and registered pets—with data grouped into cards (personal information; and for veterinarians, professional details and veterinary clinic information).

### Fixed
- The quick-action cards on the home screen (for both pet owners and veterinarians) are now uniform in size, regardless of the length of their respective subtitles.

## [1.3.0] - 2026-11-29

### Added
- In-app visual analysis camera: includes a live preview with a guide frame, image capture, a scanning effect while the model processes the data, and a final view showing the model’s detection boxes, the primary finding, and the associated confidence level. Supports switching between front and rear cameras; if permissions are missing, it provides options to access the phone’s camera or photo gallery.
- Veterinarian dashboard: displays patients currently in consultation or in the clinic’s waiting room, along with daily counters and quick-access shortcuts.
- Patient cards in the directory: includes information on severe allergies, an owner contact button (for calls), weight, date of last consultation, active treatment (day x of y), and upcoming vaccinations. Also features an "In-care" filter and a search function by owner name.
- Owner dashboard: displays alerts for severe allergies, ongoing treatments (with progress tracking), and the weight of each pet.
- "AI Assistant" tab for owners; "AI Analysis" tab for veterinarians.

### Changed
- Bottom navigation bar, customized by user role. For owners: Home, My Pets, AI Assistant, and My Plan. For veterinarians: Home, Patients, Consultations, and AI Analysis (plus "My Plan" if they manage the clinic). The user profile is accessed via the avatar.

## [1.2.0] - 2026-11-27

### Added
- AI Assistance: an AI-powered chat for owners to discuss their pets (accessible via the pet profile, the dashboard, or a completed consultation), with a visible display of the current month’s remaining credits.
- AI-powered image analysis: owners can analyze skin-related photos; veterinarians can also analyze X-rays and link the analysis results to an ongoing consultation. Findings presented with percentages and in boxed sections, serving as a preliminary analysis.
- Pet treatments and prescriptions consolidated on a single screen (accessible quickly from the home screen).
- Google-based login and registration (Android and web); upon first use, the system prompts the user to specify whether the account belongs to a pet owner or a veterinary clinic.
- Deployment via Firebase: Hosting for the web application and App Distribution for the Android APK, with scripts that enforce mandatory configuration.

### Changed
- Android app identifier: `com.nexoshift.petcarehub`; display name: "PetCare Hub"; release signing configured via `android/key.properties`.

## [1.1.0] - 2026-11-27

### Added
- Medical History: A comprehensive medical record for the pet, including allergies (loggable by both owners and veterinarians), vaccinations with booster tracking (veterinarian-only), and a timeline of completed consultations and validated medical tests.
- History Access Permissions: Pet owners can grant a clinic temporary access (1 to 72 hours) to their pet's full medical history directly through the app, with the option to revoke access at any time. Veterinarians can see whether they have active access or a prompt to request it from the owner.

## [1.0.0] - 2026-11-27

Initial version compatible with backend **2.1.0**.

### Added
- IAM (Identity and Access Management): Welcome screen, registration (for owners or clinics), login, password recovery and reset, and a mandatory password change for veterinarians using a temporary password.
- Profiles: Two-step onboarding process; owner profiles (with photo); pet profiles (with photo and a unique sharing code); and a patient directory for veterinary clinics.
- Clinical Attention: A multi-phase consultation workflow (anamnesis, physiological assessment, clinical findings, diagnosis, and completion), along with a medical history view and a read-only summary for pet owners.
- Clinical Exams: Requesting, viewing results, managing files, and validating medical tests. - Subscriptions: **My Plan** screen displaying actual plans from the backend; payment via **Stripe Checkout**; payment verification upon returning to the app; options to cancel or resume subscription renewal; and notifications when an active plan is missing or a limit has been reached.
- Treatments and prescriptions within a consultation (recorded by the veterinarian; visible to the owner in the consultation details).
- Archiving and restoring pets.

### Changed
- Specifying the examination type is now mandatory (the backend—version 2.1.0—returns a 400 error if it is omitted).
- Attempting to create a new consultation when one is already open for a pet now triggers a notification and redirects the user to the ongoing consultation (409 error).

### Fixed
- Registering a patient now includes the pet's code (required by the backend as proof of owner consent).