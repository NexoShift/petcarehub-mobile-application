import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare_mobile_application/clinical_exams/application/clinical_exams_store.dart';
import 'package:petcare_mobile_application/clinical_exams/domain/model/open_consultation.dart';
import 'package:petcare_mobile_application/clinical_exams/presentation/widgets/request_exam_sheet.dart';
import 'package:provider/provider.dart';

import '../support/clinical_exams_fakes.dart';

void main() {
  late FakeClinicalExamsRepository repository;

  setUp(() {
    repository = FakeClinicalExamsRepository()
      ..openConsultations[1] = [OpenConsultation(id: 9, reason: 'Tos', createdAt: DateTime(2026, 11, 20))];
  });

  Future<void> openSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ClinicalExamsStore(repository: repository),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showRequestExamSheet(context, petId: 1),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('la indicación es obligatoria (backend 2.1.0)', (tester) async {
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('exam.type.radiography')));
    await tester.tap(find.byKey(const Key('exam.submit')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Escribe la indicación'), findsOneWidget);
    expect(repository.calls, isNot(contains('request')));

    await tester.enterText(find.byKey(const Key('exam.indication')), 'Descartar neumonía');
    await tester.tap(find.byKey(const Key('exam.submit')));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('request'));
    expect(repository.exams.values.single.indication, 'Descartar neumonía');
  });
}
