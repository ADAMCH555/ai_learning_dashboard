import 'package:ai_learning_dashboard/models/assessment.dart';
import 'package:ai_learning_dashboard/models/learning_module.dart';
import 'package:ai_learning_dashboard/providers/learning_provider.dart';
import 'package:ai_learning_dashboard/services/ml_prediction_service.dart';

/// Deterministic scenario: declining Dart, improving Flutter, one ML score,
/// and an unassessed database module. Independent of the app's demo data.
LearningProvider createLearningProvider({MlPredictionService? mlService}) {
  return LearningProvider(
    mlService: mlService,
    initialModules: const [
      LearningModule(id: 'dart', name: 'Dart', coefficient: 2),
      LearningModule(id: 'flutter', name: 'Flutter', coefficient: 3),
      LearningModule(id: 'ml', name: 'Machine Learning', coefficient: 3),
      LearningModule(id: 'db', name: 'Bases de Données', coefficient: 1.5),
    ],
    initialAssessments: [
      _assessment('dart-1', 'dart', 14, 1, 90),
      _assessment('dart-2', 'dart', 11, 14, 75),
      _assessment('dart-3', 'dart', 8, 28, 60),
      _assessment('flutter-1', 'flutter', 13, 8, 120),
      _assessment('flutter-2', 'flutter', 16, 25, 105),
      _assessment('ml-1', 'ml', 14.5, 22, 80),
    ],
  );
}

Assessment _assessment(
  String id,
  String moduleId,
  double score,
  int day,
  int duration,
) => Assessment(
  id: id,
  moduleId: moduleId,
  score: score,
  date: DateTime.utc(2026, 1, day),
  durationMinutes: duration,
);
