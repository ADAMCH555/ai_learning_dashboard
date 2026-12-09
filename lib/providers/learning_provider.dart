import 'package:flutter/foundation.dart';

import '../data/mock_data.dart';
import '../data/recommendation_engine.dart';
import '../models/assessment.dart';
import '../models/learning_module.dart';
import '../models/learning_recommendation.dart';

class LearningProvider extends ChangeNotifier {
  LearningProvider() {
    _modules = [...MockData.modules];
    _assessments = MockData.assessments;
  }

  List<LearningModule> _modules = [];
  List<Assessment> _assessments = [];

  List<LearningModule> get modules => List.unmodifiable(_modules);

  List<Assessment> get assessments {
    final sorted = [..._assessments]..sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(sorted);
  }

  double? get globalWeightedAverage {
    double weightedSum = 0;
    double coefficientSum = 0;
    for (final module in _modules) {
      final moduleAssessments = _assessments
          .where((item) => item.moduleId == module.id)
          .toList();
      final metrics = computeMetrics(moduleAssessments);
      if (metrics.average != null) {
        weightedSum += metrics.average! * module.coefficient;
        coefficientSum += module.coefficient;
      }
    }
    if (coefficientSum == 0) return null;
    return weightedSum / coefficientSum;
  }

  int get totalDurationMinutes =>
      _assessments.fold(0, (sum, item) => sum + item.durationMinutes);

  List<LearningRecommendation> get recommendations {
    final result = _modules
        .map(
          (module) => evaluateModule(
            module,
            computeMetrics(
              _assessments.where((item) => item.moduleId == module.id).toList(),
            ),
          ),
        )
        .toList();
    const rank = {
      RecommendationPriority.forte: 0,
      RecommendationPriority.moyenne: 1,
      RecommendationPriority.faible: 2,
    };
    result.sort((a, b) => rank[a.priority]!.compareTo(rank[b.priority]!));
    return result;
  }

  ModuleMetrics metricsForModule(String moduleId) => computeMetrics(
    _assessments.where((item) => item.moduleId == moduleId).toList(),
  );

  List<Assessment> assessmentsForModule(String moduleId) =>
      assessments.where((item) => item.moduleId == moduleId).toList();

  int durationForModule(String moduleId) => _assessments
      .where((item) => item.moduleId == moduleId)
      .fold(0, (sum, item) => sum + item.durationMinutes);

  void addAssessment({
    required String moduleId,
    required double score,
    required DateTime date,
    required int durationMinutes,
  }) {
    if (score < 0 || score > 20) {
      throw ArgumentError.value(score, 'score', 'Score must be 0 to 20');
    }
    if (durationMinutes <= 0) {
      throw ArgumentError.value(
        durationMinutes,
        'durationMinutes',
        'Duration must be positive',
      );
    }
    _assessments.add(
      Assessment(
        id: 'assessment-${DateTime.now().microsecondsSinceEpoch}',
        moduleId: moduleId,
        score: score,
        date: date,
        durationMinutes: durationMinutes,
      ),
    );
    notifyListeners();
  }

  void updateAssessment(Assessment updated) {
    if (updated.score < 0 || updated.score > 20) {
      throw ArgumentError.value(
        updated.score,
        'score',
        'Score must be 0 to 20',
      );
    }
    if (updated.durationMinutes <= 0) {
      throw ArgumentError.value(
        updated.durationMinutes,
        'durationMinutes',
        'Duration must be positive',
      );
    }
    final index = _assessments.indexWhere((item) => item.id == updated.id);
    if (index != -1) {
      _assessments[index] = updated;
      notifyListeners();
    }
  }

  void deleteAssessment(String id) {
    _assessments.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  void addModule(String name, double coefficient) {
    if (name.trim().isEmpty) return;
    if (coefficient <= 0) {
      throw ArgumentError.value(
        coefficient,
        'coefficient',
        'Coefficient must be positive',
      );
    }
    _modules.add(
      LearningModule(
        id: 'module-${DateTime.now().microsecondsSinceEpoch}',
        name: name.trim(),
        coefficient: coefficient,
      ),
    );
    notifyListeners();
  }

  void deleteModule(String id) {
    final removed = _modules.any((module) => module.id == id);
    if (!removed) return;
    _modules.removeWhere((module) => module.id == id);
    _assessments.removeWhere((assessment) => assessment.moduleId == id);
    notifyListeners();
  }

  List<Assessment> filteredAssessments({int? lastDays, String? moduleId}) {
    final now = DateTime.now();
    Iterable<Assessment> result = _assessments;
    if (lastDays != null) {
      final cutoff = now.subtract(Duration(days: lastDays));
      result = result.where((item) => !item.date.isBefore(cutoff));
    }
    if (moduleId != null) {
      result = result.where((item) => item.moduleId == moduleId);
    }
    final list = result.toList()..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }
}
