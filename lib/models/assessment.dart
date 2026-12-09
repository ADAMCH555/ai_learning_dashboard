class Assessment {

  final String id;
  final String moduleId;
  final double score;
  final DateTime date;
  final int durationMinutes;


  Assessment({
    required this.id,
    required this.moduleId,
    required this.score,
    required this.date,
    required this.durationMinutes,
  }) : assert(score >= 0 && score <= 20);

 

  Assessment copyWith({
    String? id,
    String? moduleId,
    double? score,
    DateTime? date,
    int? durationMinutes,
  }) {
    return Assessment(
      id: id ?? this.id,
      moduleId: moduleId ?? this.moduleId,
      score: score ?? this.score,
      date: date ?? this.date,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }
}
