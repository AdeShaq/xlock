class WeeklyReport {
  final String weekStartDate;
  final String weekEndDate;
  final String generatedDate;
  final String overallGrade;
  final double overallScore;
  final Map<String, double> pillarScores;
  final int streakAtEnd;
  final int streakDelta;
  final double avgWaterIntake;
  final int workoutCount;
  final int focusSessionCount;
  final int spiritualLogCount;
  final String coachVerdict;
  final List<String> strengths;
  final List<String> weaknesses;

  WeeklyReport({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.generatedDate,
    required this.overallGrade,
    required this.overallScore,
    required this.pillarScores,
    required this.streakAtEnd,
    required this.streakDelta,
    required this.avgWaterIntake,
    required this.workoutCount,
    required this.focusSessionCount,
    required this.spiritualLogCount,
    required this.coachVerdict,
    required this.strengths,
    required this.weaknesses,
  });

  factory WeeklyReport.fromJson(Map<String, dynamic> json) {
    return WeeklyReport(
      weekStartDate: json['weekStartDate'] as String,
      weekEndDate: json['weekEndDate'] as String,
      generatedDate: json['generatedDate'] as String,
      overallGrade: json['overallGrade'] as String,
      overallScore: (json['overallScore'] as num).toDouble(),
      pillarScores: Map<String, double>.from(
        (json['pillarScores'] as Map).map(
          (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
        ),
      ),
      streakAtEnd: json['streakAtEnd'] as int,
      streakDelta: json['streakDelta'] as int,
      avgWaterIntake: (json['avgWaterIntake'] as num).toDouble(),
      workoutCount: json['workoutCount'] as int,
      focusSessionCount: json['focusSessionCount'] as int,
      spiritualLogCount: json['spiritualLogCount'] as int,
      coachVerdict: json['coachVerdict'] as String,
      strengths: List<String>.from(json['strengths'] as List),
      weaknesses: List<String>.from(json['weaknesses'] as List),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekStartDate': weekStartDate,
      'weekEndDate': weekEndDate,
      'generatedDate': generatedDate,
      'overallGrade': overallGrade,
      'overallScore': overallScore,
      'pillarScores': pillarScores,
      'streakAtEnd': streakAtEnd,
      'streakDelta': streakDelta,
      'avgWaterIntake': avgWaterIntake,
      'workoutCount': workoutCount,
      'focusSessionCount': focusSessionCount,
      'spiritualLogCount': spiritualLogCount,
      'coachVerdict': coachVerdict,
      'strengths': strengths,
      'weaknesses': weaknesses,
    };
  }
}
