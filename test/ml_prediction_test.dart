import 'dart:async';
import 'dart:convert';

import 'package:ai_learning_dashboard/models/assessment.dart';
import 'package:ai_learning_dashboard/models/learning_module.dart';
import 'package:ai_learning_dashboard/models/learning_recommendation.dart';
import 'package:ai_learning_dashboard/services/ml_prediction_service.dart';
import 'package:ai_learning_dashboard/screens/recommendations_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'fixtures/learning_fixture.dart';

const module = LearningModule(id: 'dart', name: 'Dart', coefficient: 2);
final history = [
  Assessment(
    id: 'new',
    moduleId: 'dart',
    score: 10,
    date: DateTime(2026, 2, 2),
    durationMinutes: 40,
  ),
  Assessment(
    id: 'old',
    moduleId: 'dart',
    score: 14,
    date: DateTime(2026, 2, 1),
    durationMinutes: 20,
  ),
];
const metadata = {
  'status': 'ok',
  'model': 'Ridge Regression',
  'metrics': {'mae': 0.682, 'r2': 0.963},
  'limitations': 'Données synthétiques anonymisées.',
};
const prediction = {
  'predicted_next_score': 11.2,
  'priority': 'moyenne',
  'reason': 'Consolider les bases.',
  'badge': 'Modèle IA (Ridge Regression)',
};

void main() {
  test('healthy server without ML skips prediction requests', () async {
    final service = MlPredictionService(
      client: MockClient((request) async {
        expect(request.url.path, '/health');
        expect(request.method, 'GET');
        return _jsonResponse({
          ...metadata,
          'ml_available': false,
          'gemini_configured': true,
        });
      }),
    );
    addTearDown(service.dispose);
    final result = await service.generate(
      modules: [module],
      assessments: history,
    );
    expect(result.isServerAvailable, isFalse);
    expect(result.recommendations.single.predictedScore, isNull);
    expect(
      result.recommendations.single.simulationTag,
      'Simulation locale (Repli)',
    );
  });

  testWidgets('mode selector hides metadata and can return to offline rules', (
    tester,
  ) async {
    final service = MlPredictionService(
      client: MockClient(
        (request) async => _jsonResponse(
          request.url.path == '/health' ? metadata : prediction,
        ),
      ),
    );
    final provider = createLearningProvider(mlService: service);
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: RecommendationsScreen())),
      ),
    );
    expect(find.textContaining('Simulation locale —'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(provider.useMlModel, isTrue);
    expect(find.textContaining('MAE : 0.682 · R² : 0.963'), findsNothing);
    expect(
      find.textContaining('Données synthétiques anonymisées.'),
      findsNothing,
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(provider.useMlModel, isFalse);
    expect(find.textContaining('Simulation locale —'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('posts chronological features and retains ML metadata', () async {
    final service = MlPredictionService(
      client: MockClient((request) async {
        if (request.url.path == '/health') {
          return _jsonResponse(metadata);
        }
        expect(jsonDecode(request.body), {
          'module_name': 'Dart',
          'average_score': 12.0,
          'last_score': 10.0,
          'trend_delta': -4.0,
          'total_minutes': 60,
          'assessment_count': 2,
          'coefficient': 2.0,
        });
        return _jsonResponse(prediction);
      }),
    );
    addTearDown(service.dispose);
    final result = await service.generate(
      modules: [module],
      assessments: history,
    );
    expect(result.isServerAvailable, isTrue);
    expect(result.mae, 0.682);
    expect(result.r2, 0.963);
    expect(result.recommendations.single.predictedScore, 11.2);
  });

  test('short histories use local rules without POST', () async {
    final service = MlPredictionService(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        return _jsonResponse(metadata);
      }),
    );
    addTearDown(service.dispose);
    for (final assessments in [<Assessment>[], history.take(1).toList()]) {
      final result = await service.generate(
        modules: [module],
        assessments: assessments,
      );
      expect(result.recommendations.single.predictedScore, isNull);
      expect(
        result.recommendations.single.reason,
        contains('Historique insuffisant'),
      );
    }
  });

  test('offline, timeout, invalid JSON and invalid scores fall back', () async {
    for (final failure in [
      'offline',
      'timeout',
      'json',
      'score',
      'priority',
      'http',
    ]) {
      final service = MlPredictionService(
        timeout: const Duration(milliseconds: 10),
        client: MockClient((request) async {
          if (failure == 'offline') throw http.ClientException('offline');
          if (failure == 'timeout') return Completer<http.Response>().future;
          if (request.url.path == '/health') {
            return _jsonResponse(metadata);
          }
          if (failure == 'json') return http.Response('{', 200);
          if (failure == 'http') return http.Response('{}', 503);
          return http.Response(
            jsonEncode({
              ...prediction,
              if (failure == 'score') 'predicted_next_score': 21,
              if (failure == 'priority') 'priority': 'unknown',
            }),
            200,
          );
        }),
      );
      final result = await service.generate(
        modules: [module],
        assessments: history,
      );
      expect(
        result.recommendations.single.simulationTag,
        'Simulation locale (Repli)',
        reason: failure,
      );
      expect(result.recommendations.single.predictedScore, isNull);
      service.dispose();
    }
  });

  test('partial failure preserves valid ML predictions', () async {
    const other = LearningModule(id: 'other', name: 'Autre', coefficient: 1);
    final service = MlPredictionService(
      client: MockClient((request) async {
        if (request.url.path == '/health') {
          return _jsonResponse(metadata);
        }
        if (jsonDecode(request.body)['module_name'] == 'Autre') {
          return http.Response('{}', 503);
        }
        return _jsonResponse(prediction);
      }),
    );
    addTearDown(service.dispose);
    final result = await service.generate(
      modules: [module, other],
      assessments: [
        ...history,
        for (final assessment in history)
          Assessment(
            id: assessment.id,
            moduleId: other.id,
            score: assessment.score,
            date: assessment.date,
            durationMinutes: assessment.durationMinutes,
          ),
      ],
    );
    expect(
      result.recommendations
          .where((item) => item.predictedScore != null)
          .length,
      1,
    );
    expect(
      result.recommendations
          .where((item) => item.simulationTag.contains('Repli'))
          .length,
      1,
    );
  });

  test(
    'provider ignores stale responses after edits and switching modes',
    () async {
      final service = _ControlledService();
      final provider = createLearningProvider(mlService: service);
      addTearDown(provider.dispose);
      final first = provider.toggleMlMode(true);
      provider.deleteModule('dart');
      expect(service.pending.length, 2);
      service.pending[1].complete(_result('new'));
      await Future<void>.delayed(Duration.zero);
      service.pending[0].complete(_result('stale'));
      await first;
      expect(provider.recommendations.single.reason, 'new');
      final next = provider.refreshMlPredictions();
      await provider.toggleMlMode(false);
      service.pending[2].complete(_result('late'));
      await next;
      expect(provider.useMlModel, isFalse);
      expect(provider.isLoadingMl, isFalse);
      expect(
        provider.recommendations.any((item) => item.reason == 'late'),
        isFalse,
      );
    },
  );

  test('provider ignores responses after disposal', () async {
    final service = _ControlledService();
    final provider = createLearningProvider(mlService: service);
    final pending = provider.toggleMlMode(true);
    provider.dispose();
    service.pending.single.complete(_result('late'));
    await pending;
  });
}

http.Response _jsonResponse(Map<String, dynamic> data) => http.Response.bytes(
  utf8.encode(jsonEncode(data)),
  200,
  headers: {'content-type': 'application/json'},
);

MlPredictionResult _result(String reason) => MlPredictionResult(
  recommendations: [
    LearningRecommendation(
      moduleId: 'test',
      moduleName: 'Test',
      reason: reason,
      priority: RecommendationPriority.moyenne,
      predictedScore: 12,
    ),
  ],
  isServerAvailable: true,
);

class _ControlledService extends MlPredictionService {
  final pending = <Completer<MlPredictionResult>>[];
  @override
  Future<MlPredictionResult> generate({
    required List<LearningModule> modules,
    required List<Assessment> assessments,
  }) {
    final completer = Completer<MlPredictionResult>();
    pending.add(completer);
    return completer.future;
  }
}
