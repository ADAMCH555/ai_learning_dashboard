import 'package:ai_learning_dashboard/screens/assessment_form_screen.dart';
import 'package:ai_learning_dashboard/screens/modules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fixtures/learning_fixture.dart';

void main() {
  test('invalid numbers and module references leave state unchanged', () {
    final provider = createLearningProvider();
    addTearDown(provider.dispose);
    final modules = provider.modules;
    final assessments = provider.assessments;
    var notifications = 0;
    provider.addListener(() => notifications++);
    for (final value in [
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ]) {
      expect(() => provider.addModule('Test', value), throwsArgumentError);
      expect(
        () => provider.addAssessment(
          moduleId: modules.first.id,
          score: value,
          date: DateTime(2026),
          durationMinutes: 30,
        ),
        throwsArgumentError,
      );
    }
    expect(
      () => provider.addAssessment(
        moduleId: 'missing-module',
        score: 12,
        date: DateTime(2026),
        durationMinutes: 30,
      ),
      throwsArgumentError,
    );
    expect(
      () => provider.updateAssessment(
        assessments.first.copyWith(moduleId: 'missing-module'),
      ),
      throwsArgumentError,
    );
    expect(provider.modules, modules);
    expect(provider.assessments, assessments);
    expect(notifications, 0);
    provider.updateAssessment(assessments.first.copyWith(score: 0));
    provider.updateAssessment(assessments.first.copyWith(score: 20));
    expect(notifications, 2);
  });

  testWidgets('assessment form rejects non-finite scores', (tester) async {
    final provider = createLearningProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AssessmentFormScreen()),
      ),
    );
    final count = provider.assessments.length;
    await tester.enterText(find.byType(TextFormField).last, '30');
    for (final value in ['NaN', 'Infinity', '-Infinity']) {
      await tester.enterText(find.byType(TextFormField).first, value);
      await tester.ensureVisible(find.text('Sauvegarder'));
      await tester.tap(find.text('Sauvegarder'));
      await tester.pump();
      expect(find.text('Veuillez saisir un nombre valide'), findsOneWidget);
      expect(provider.assessments.length, count);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('module form rejects non-finite coefficients', (tester) async {
    final provider = createLearningProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: ModulesScreen())),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Ajouter un module'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(OutlinedButton, 'Ajouter un module'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un module'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Test');
    final count = provider.modules.length;
    for (final value in ['NaN', 'Infinity', '-Infinity']) {
      await tester.enterText(find.byType(TextFormField).last, value);
      await tester.tap(find.text('Ajouter'));
      await tester.pump();
      expect(find.text('Coefficient strictement positif'), findsOneWidget);
      expect(provider.modules.length, count);
      expect(tester.takeException(), isNull);
    }
  });
}
