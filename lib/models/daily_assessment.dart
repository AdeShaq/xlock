class DailyAssessmentLog {
  final String dateString;
  final Map<String, String> answers; // Question -> Answer

  DailyAssessmentLog({
    required this.dateString,
    required this.answers,
  });

  Map<String, dynamic> toJson() => {
    'dateString': dateString,
    'answers': answers,
  };

  factory DailyAssessmentLog.fromJson(Map<String, dynamic> json) {
    return DailyAssessmentLog(
      dateString: json['dateString'] ?? '',
      answers: Map<String, String>.from(json['answers'] ?? {}),
    );
  }
}
