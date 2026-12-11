import '../models/assessment.dart';
import '../models/learning_module.dart';

class MockData {
  static const modules = <LearningModule>[
    LearningModule(id: 'flutter', name: 'Flutter', coefficient: 1.5),
    LearningModule(id: 'ml', name: 'Machine Learning', coefficient: 3.0),
    LearningModule(id: 'iot', name: 'IoT', coefficient: 2),
    LearningModule(id: 'dl', name: 'Deep Learning', coefficient: 3),
    LearningModule(id: 'va', name: 'Vision Artificielle', coefficient: 2),


  ];

  static List<Assessment> get assessments {
    final now = DateTime.now();
    DateTime ago(int days) =>
        DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
    return [      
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
      Assessment(
        id: 'ml-2',
        moduleId: 'ml',
        score: 16.8,
        date: ago(8),
        durationMinutes: 60,
      ),
      Assessment(
        id: 'va-1',
        moduleId: 'va',
        score: 8,
        date: ago(8),
        durationMinutes: 80,
      ),
      Assessment(
        id: 'va-2',
        moduleId: 'va',
        score: 12,
        date: ago(15),
        durationMinutes: 60,
      ),
      Assessment(
        id: 'iot-1',
        moduleId: 'iot',
        score: 17.5,
        date: ago(20),
        durationMinutes: 90,
      ),
      Assessment(
        id: 'iot-2',
        moduleId: 'iot',
        score: 17.5,
        date: ago(2),
        durationMinutes: 30,
      ),
      Assessment(
        id: 'dl-1',
        moduleId: 'dl',
        score: 16.95,
        date: ago(30),
        durationMinutes: 90,
      ),
      Assessment(
        id: 'dl-2',
        moduleId: 'dl',
        score: 17.5,
        date: ago(1),
        durationMinutes: 45,
      ),
    ];
  }
}
