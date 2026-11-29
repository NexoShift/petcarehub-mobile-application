import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/app/dependencies.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/entities/prescription.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/entities/treatment.dart';
import 'package:petcare_mobile_application/clinical_attention/domain/model/value_objects/treatment_status.dart';
import 'package:petcare_mobile_application/iam/infrastructure/session_storage.dart';
import 'package:petcare_mobile_application/profiles/domain/model/species.dart';

import '../support/fakes.dart';

/// Inicio del dueño (MM-04): alerta de alergia grave, tratamiento en curso con
/// su avance y el peso en cada tarjeta. Todo con datos de los repositorios falsos.
void main() {
  late FakeConsultationsRepository consultations;
  late FakeMedicalHistoryRepository medicalHistory;
  final today = DateUtils.dateOnly(DateTime.now());

  setUp(() {
    consultations = FakeConsultationsRepository()
      ..add(
        consultation(
          id: 10,
          petId: 1,
          date: today.subtract(const Duration(days: 2)),
          diagnoses: [diagnosis()],
          assessments: [assessment(weightKg: 28.5)],
          treatments: [
            Treatment(
              id: 1,
              description: 'Antibiótico oral',
              instruction: 'Con comida',
              startDate: today.subtract(const Duration(days: 2)),
              endDate: today.add(const Duration(days: 4)),
              status: TreatmentStatus.active,
              createdAt: today,
            ),
          ],
          prescriptions: [
            Prescription(
              id: 89,
              issuedAt: today,
              medications: const [
                Medication(
                  id: 1,
                  name: 'Amoxicilina + Ácido Clavulánico',
                  dosage: '500 mg',
                  frequency: '1 tableta cada 12 horas',
                  duration: '7 días',
                ),
              ],
            ),
          ],
        ),
      );
    medicalHistory = FakeMedicalHistoryRepository()..histories[1] = maxHistory();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        storage: InMemorySessionStorage(initialToken: 'jwt-owner'),
        authRepository: FakeAuthRepository()..addAccount('Secreta123', ownerSession()),
        profilesRepository: FakeProfilesRepository()..petOwnersByUserId[1] = roberto,
        petsRepository: FakePetsRepository()
          ..add(pet())
          ..add(pet(id: 2, name: 'Luna', species: Species.cat, code: 'PET-LUNALUNA')),
        consultationsRepository: consultations,
        externalProfilesService: FakeExternalProfilesService(),
        historyAccessRepository: FakeHistoryAccessRepository(),
        medicalHistoryRepository: medicalHistory,
        subscriptionsRepository: FakeSubscriptionsRepository(),
        aiAssistanceRepository: FakeAiAssistanceRepository(),
        linkLauncher: FakeLinkLauncher(),
        imagePicker: FakeImagePicker(),
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('muestra la alergia grave, el tratamiento en curso y el peso', (tester) async {
    await pumpApp(tester);

    expect(find.text('Mis pacientes'), findsOneWidget);
    expect(find.byKey(const Key('ownerHome.weight.1')), findsOneWidget);
    expect(find.text('28.5 kg'), findsOneWidget);

    expect(find.byKey(const Key('ownerHome.criticalAlert')), findsOneWidget);
    expect(find.text('Alergia grave a Penicilina'), findsOneWidget);

    expect(find.byKey(const Key('ownerHome.treatment')), findsOneWidget);
    expect(find.text('Amoxicilina + Ácido Clavulánico 500 mg'), findsOneWidget);
    expect(find.text('Receta N.° 89'), findsOneWidget);
    expect(find.text('Día 3 de 7'), findsOneWidget);
    expect(find.text('43 % completado'), findsOneWidget);
  });

  testWidgets('el tratamiento abre la pantalla de tratamientos y recetas', (tester) async {
    await pumpApp(tester);
    await tapOn(tester, find.byKey(const Key('ownerHome.treatment')));
    expect(find.text('Tratamientos y recetas'), findsOneWidget);
  });

  testWidgets('al elegir otra mascota sin alergias ni tratamiento no muestra esas tarjetas', (tester) async {
    await pumpApp(tester);
    await tapOn(tester, find.text('Luna'));
    expect(find.byKey(const Key('ownerHome.criticalAlert')), findsNothing);
    expect(find.byKey(const Key('ownerHome.treatment')), findsNothing);
  });
}
