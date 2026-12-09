enum RecommendationPriority { forte, moyenne, faible }

class LearningRecommendation {

  final String moduleId;
  final String moduleName;
  final String reason;
  final RecommendationPriority priority;
  final String simulationTag;

  
  const LearningRecommendation({
    required this.moduleId,
    required this.moduleName,
    required this.reason,
    required this.priority,
    this.simulationTag = 'Simulation locale',
  });

  
}
