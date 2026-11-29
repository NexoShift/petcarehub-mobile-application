# PetCare Hub Mobile Application

PetCare Hub Mobile Application is the Flutter app of PetCare Hub for **pet owners** and **veterinarians**. It is built on the foundations of Domain-Driven Design (DDD), mirrors the bounded contexts of the PetCare Hub Platform (Spring Boot API), and gives every pet a longitudinal clinical record that the owner carries in the phone: consultations, clinical exams, treatments and prescriptions, shared with any clinic that attends the pet.

---

## Tech Stack

- **Language:** Dart 3.14
- **Framework:** Flutter 3.50 (Android, Web)
- **UI:** Material 3 (`material_ui`), Google Fonts
- **State management:** `provider` with `ChangeNotifier` stores
- **Navigation:** `go_router` 18 with route guards
- **HTTP:** `http` + `http_parser` (JSON and multipart)
- **Secure storage:** `flutter_secure_storage` (JWT)
- **Device:** `image_picker` (camera and gallery), `url_launcher` (Stripe Checkout)
- **Testing:** `flutter_test` (unit and widget tests with in-memory fakes)
- **Backend:** PetCare Hub Platform **2.1.0** or later

---

## Features (v1.1.0)

| Bounded context | Pet owner | Veterinarian |
|---|---|---|
| IAM | Sign up, sign in, password recovery and change | Sign in; mandatory change of the temporary password |
| Profiles | Profile with photo, pets (create, edit, photo, archive and restore), shareable pet code | Clinic patients directory, register a patient with its pet code |
| Subscriptions | Plans, payment with Stripe Checkout, cancel or resume renewal | (the clinic admin pays the clinic plan) |
| Clinical Attention | Clinical history and read-only consultation detail with treatments and prescriptions | Consultation by phases (anamnesis, assessment, findings, diagnosis, treatments, prescriptions, completion) |
| Clinical Exams | Exams and validated results | Request exams (indication required), upload photos, register and validate results |
| Medical History | Allergies, vaccinations and timeline; grants a clinic access to the full history for 1 to 72 hours and revokes it | Records allergies and vaccinations; sees whether the owner granted access |

---

## Prerequisites

- Flutter SDK 3.50+ (`flutter --version`)
- Android Studio with the Android SDK (for the APK) or Chrome (for the web)
- A running PetCare Hub Platform 2.1.0+ (local or Azure)

---

## Project Structure

The app is organized into bounded contexts following Layered Domain-Driven Design:

```text
lib/
├── app/                 # Composition root (dependencies.dart), router, routes and guards
├── iam/                 # Identity and Access Management (session, sign in/up, passwords)
├── profiles/            # Profiles (pet owners, pets, clinics, veterinarians, patients)
├── subscriptions/       # Plans, subscription and Stripe Checkout
├── clinical_attention/  # Consultations, treatments and prescriptions
├── clinical_exams/      # Exam requests, results and files
├── medical_history/     # Allergies, vaccinations and timeline
├── home/                # Owner and veterinarian dashboards
└── shared/              # ApiClient, environment, theme and common widgets
```

Each bounded context follows the same 4 layers:
- `domain`: models, value objects, commands and repository interfaces (no Flutter code).
- `application`: stores (`ChangeNotifier`) that orchestrate the use cases.
- `infrastructure`: HTTP adapters (`*Api`) and platform adapters.
- `presentation`: views, widgets and user messages in Spanish.

`buildApp()` in `lib/app/dependencies.dart` is the only place that creates concrete implementations; tests pass in-memory fakes from `test/support/`.

---

## Configuration

Settings are passed at build time with `--dart-define`:

| Variable | Description | Example |
|---|---|---|
| `API_BASE_URL` | Backend base URL including `/api/v1` | `http://10.0.2.2:8080/api/v1` (Android emulator → your PC) |

Without `API_BASE_URL` the app uses the PetCare Hub Platform deployed on Azure.

---

## Getting Started

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
```

Web (the backend must allow `http://localhost:5500` in `CORS_ALLOWED_ORIGINS`):

```bash
flutter run -d chrome --web-port 5500 --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

---

## Testing

```bash
flutter analyze
flutter test
```

Tests never call the network: every repository has an in-memory fake in `test/support/`.

---

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) for the branching model, commit messages and pull request rules. Release notes are in [CHANGELOG.md](CHANGELOG.md).

---

## Team

**NexoShift** · *Arquitectura de Software Emergentes* · UPC

---

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
