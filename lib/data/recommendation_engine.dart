import '../models/assessment.dart';
import '../models/learning_module.dart';
import '../models/learning_recommendation.dart';

enum TrendStatus { up, down, stable, unavailable }

class ModuleMetrics {

  final double? average;
  final TrendStatus trend;
  final double delta;
  
  const ModuleMetrics({
    required this.average,
    required this.trend,
    required this.delta,
  });

  

  String get trendLabel {
    switch (trend) {
      case TrendStatus.up:
        return 'En hausse (+${delta.toStringAsFixed(1)})';
      case TrendStatus.down:
        return 'En baisse (${delta.toStringAsFixed(1)})';
      case TrendStatus.stable:
        return 'Stable (0.0)';
      case TrendStatus.unavailable:
        return 'Tendance indisponible';
    }
  }
}

ModuleMetrics computeMetrics(List<Assessment> assessments) {
  final sorted = [...assessments]..sort((a, b) => a.date.compareTo(b.date));
  if (sorted.isEmpty) {
    return const ModuleMetrics(
      average: null,
      trend: TrendStatus.unavailable,
      delta: 0,
    );
  }
  final average =
      sorted.fold<double>(0, (sum, item) => sum + item.score) / sorted.length;
  if (sorted.length == 1) {
    return ModuleMetrics(
      average: average,
      trend: TrendStatus.unavailable,
      delta: 0,
    );
  }
  final delta = sorted.last.score - sorted[sorted.length - 2].score;
  final trend = delta > 0.25
      ? TrendStatus.up
      : delta < -0.25
      ? TrendStatus.down
      : TrendStatus.stable;
  return ModuleMetrics(average: average, trend: trend, delta: delta);
}

LearningRecommendation evaluateModule(
  LearningModule module,
  ModuleMetrics metrics,
) {
  if (metrics.average == null) {
    return LearningRecommendation(
      moduleId: module.id,
      moduleName: module.name,
      priority: RecommendationPriority.moyenne,
      reason: 'Aucune évaluation enregistrée : planifier un premier quiz de diagnostic.',
    );
  }
  final average = metrics.average!;
  if (average < 10) {
    return LearningRecommendation(
      moduleId: module.id,
      moduleName: module.name,
      priority: RecommendationPriority.forte,
      reason:
          'Moyenne insuffisante (${average.toStringAsFixed(1)}/20) : reprendre les bases et refaire les exercices.',
    );
  }
  if (metrics.trend == TrendStatus.down) {
    return LearningRecommendation(
      moduleId: module.id,
      moduleName: module.name,
      priority: module.coefficient >= 2.0
          ? RecommendationPriority.forte
          : RecommendationPriority.moyenne,
      reason: 'Tendance descendante détectée : prévoir une révision ciblée sur le dernier chapitre.',
    );
  }
  if (average < 13) {
    return LearningRecommendation(
      moduleId: module.id,
      moduleName: module.name,
      priority: RecommendationPriority.moyenne,
      reason: 'Résultats corrects : maintenir un rythme régulier.',
    );
  }
  return LearningRecommendation(
    moduleId: module.id,
    moduleName: module.name,
    priority: RecommendationPriority.faible,
    reason: 'Bonne maîtrise : continuer l’approfondissement.',
  );
}
