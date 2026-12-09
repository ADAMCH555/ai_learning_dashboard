import '../models/assessment.dart';
import '../models/learning_module.dart';

class MockData {
  static const modules = <LearningModule>[
    LearningModule(id: 'dart', name: 'Dart', coefficient: 2.0),
    LearningModule(id: 'flutter', name: 'Flutter', coefficient: 3.0),
    LearningModule(id: 'ml', name: 'Machine Learning', coefficient: 3.0),
    LearningModule(id: 'db', name: 'Bases de Données', coefficient: 1.5),
  ];

  static List<Assessment> get assessments {
    final now = DateTime.now();
    DateTime ago(int days) =>
        DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
    return [
      Assessment(
        id: 'dart-1',
        moduleId: 'dart',
        score: 14,
        date: ago(28),
        durationMinutes: 90,
      ),
      Assessment(
        id: 'dart-2',
        moduleId: 'dart',
        score: 11,
        date: ago(14),
        durationMinutes: 75,
      ),
      Assessment(
        id: 'dart-3',
        moduleId: 'dart',
        score: 8,
        date: ago(2),
        durationMinutes: 60,
      ),
      Assessment(
        id: 'flutter-1',
        moduleId: 'flutter',
        score: 13,
        date: ago(20),
        durationMinutes: 120,
      ),
      Assessment(
        id: 'flutter-2',
        moduleId: 'flutter',
        score: 16,
        date: ago(5),
        durationMinutes: 105,
      ),
      Assessment(
        id: 'ml-1',
        moduleId: 'ml',
        score: 14.5,
        date: ago(8),
        durationMinutes: 80,
      ),
    ];
  }
}
