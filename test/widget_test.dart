import 'package:ai_learning_dashboard/data/recommendation_engine.dart';
import 'package:ai_learning_dashboard/models/assessment.dart';
import 'package:ai_learning_dashboard/models/learning_module.dart';
import 'package:ai_learning_dashboard/models/learning_recommendation.dart';
import 'package:ai_learning_dashboard/screens/modules_screen.dart';
import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/widgets/module_radar_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fixtures/learning_fixture.dart';

void main() {
  testWidgets('date picker uses French localization', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => createLearningProvider(),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    final picker = showDatePicker(
      context: tester.element(find.byType(Scaffold).first),
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sélectionner une date'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    await picker;
  });

  testWidgets('navigation adapts to desktop and mobile widths', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => createLearningProvider(),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Mes modules').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Dart');
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Dart'), findsWidgets);
    await tester.tap(find.text('Tableau de bord'));
    await tester.pumpAndSettle();
    expect(find.text('Un aperçu clair de votre progression.'), findsOneWidget);
  });

  test('single assessment has unavailable trend', () {
    final assessments = [
      Assessment(
        id: 'ml',
        moduleId: 'ml',
        score: 14.5,
        date: DateTime(2026, 1, 1),
        durationMinutes: 60,
      ),
    ];
    final metrics = computeMetrics(assessments);

    expect(metrics.average, 14.5);
    expect(metrics.trend, TrendStatus.unavailable);
    expect(metrics.trendLabel, 'Tendance indisponible');
  });

  test('module without assessments is N/A', () {
    final metrics = computeMetrics([]);

    expect(metrics.average, isNull);
    expect(metrics.trend, TrendStatus.unavailable);
  });

  test(
    'updating the Dart last score recalculates trend and recommendation',
    () {
      final provider = createLearningProvider();
      final dart = provider.modules.firstWhere((module) => module.id == 'dart');
      final dartAssessments = provider.assessments
          .where((assessment) => assessment.moduleId == dart.id)
          .toList();
      final last = dartAssessments.first;
      provider.updateAssessment(last.copyWith(score: 18));

      final metrics = provider.metricsForModule(dart.id);
      final recommendation = provider.recommendations.firstWhere(
        (item) => item.moduleId == dart.id,
      );

      expect(metrics.average, greaterThan(13));
      expect(metrics.trend, TrendStatus.up);
      expect(recommendation.priority, RecommendationPriority.faible);
    },
  );

  test('scores outside the valid range are rejected', () {
    final provider = createLearningProvider();
    expect(
      () => provider.addAssessment(
        moduleId: 'dart',
        score: -2,
        date: DateTime.now(),
        durationMinutes: 30,
      ),
      throwsArgumentError,
    );
    expect(
      () => provider.addAssessment(
        moduleId: 'dart',
        score: 21,
        date: DateTime.now(),
        durationMinutes: 30,
      ),
      throwsArgumentError,
    );
  });

  test('Dart initial trend is descending', () {
    final provider = createLearningProvider();
    final metrics = provider.metricsForModule('dart');
    expect(metrics.trend, TrendStatus.down);
  });

  test('deleting a module also removes its assessments', () {
    final provider = createLearningProvider();
    final initialAssessmentCount = provider.assessments.length;

    provider.deleteModule('dart');

    expect(provider.modules.any((module) => module.id == 'dart'), isFalse);
    expect(
      provider.assessments.any((assessment) => assessment.moduleId == 'dart'),
      isFalse,
    );
    expect(provider.assessments.length, lessThan(initialAssessmentCount));
  });

  testWidgets('module delete asks for confirmation before removing it', (
    tester,
  ) async {
    final provider = createLearningProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: ModulesScreen())),
      ),
    );

    await tester.tap(find.byTooltip('Supprimer le module').first);
    await tester.pumpAndSettle();
    expect(find.text('Supprimer ce module ?'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(provider.modules.any((module) => module.id == 'dart'), isTrue);

    await tester.tap(find.byTooltip('Supprimer le module').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(provider.modules.any((module) => module.id == 'dart'), isFalse);
  });

  testWidgets('radar chart lists modules and handles missing averages', (
    tester,
  ) async {
    const modules = [
      LearningModule(id: 'dart', name: 'Dart', coefficient: 2),
      LearningModule(id: 'db', name: 'Bases de Données', coefficient: 1.5),
      LearningModule(id: 'flutter', name: 'Flutter', coefficient: 3),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ModuleRadarChart(
            modules: modules,
            averages: const {'dart': 12.5, 'db': null, 'flutter': 16},
          ),
        ),
      ),
    );

    expect(find.text('Dart'), findsOneWidget);
    expect(find.text('Bases de Données'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Non évalué'), findsOneWidget);
    expect(find.byKey(const ValueKey('module-radar')), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    expect(find.text('À consolider'), findsOneWidget);
    expect(find.text('Acquis'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Dart')).dy,
      lessThan(tester.getTopLeft(find.text('Flutter')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Flutter')).dy,
      lessThan(tester.getTopLeft(find.text('Bases de Données')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('radar excludes unrated modules and links weakest to advice', (
    tester,
  ) async {
    const modules = [
      LearningModule(id: 'dart', name: 'Dart', coefficient: 1),
      LearningModule(id: 'flutter', name: 'Flutter', coefficient: 1),
      LearningModule(id: 'ml', name: 'ML', coefficient: 1),
      LearningModule(id: 'db', name: 'DB', coefficient: 1),
    ];
    String? reviewed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ModuleRadarChart(
              modules: modules,
              averages: const {'dart': 8, 'flutter': 14, 'ml': 17, 'db': null},
              onReviewModule: (module) => reviewed = module.id,
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('module-radar')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('DB'), findsOneWidget);
    expect(find.text('Non évalué'), findsOneWidget);
    final tooltip = find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip && widget.message!.startsWith('Dart : 8.0 / 20'),
    );
    expect(tooltip, findsOneWidget);
    await tester.tap(tooltip);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Écart à la moyenne des modules notés : -5.0 pts'),
      findsOneWidget,
    );
    await tester.tap(find.text('Voir les thèmes à retravailler →'));
    expect(reviewed, 'dart');
    expect(tester.takeException(), isNull);
  });

  test('empty module recommendation is diagnostic', () {
    const module = LearningModule(
      id: 'db',
      name: 'Bases de Données',
      coefficient: 1.5,
    );
    final recommendation = evaluateModule(module, computeMetrics([]));

    expect(recommendation.priority, RecommendationPriority.moyenne);
    expect(recommendation.reason, contains('premier quiz de diagnostic'));
  });
}
