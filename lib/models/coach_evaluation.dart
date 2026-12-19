class CoachEvaluation {
  final String dateString;
  final String feedbackText;
  final double completionPercentage;

  CoachEvaluation({
    required this.dateString,
    required this.feedbackText,
    required this.completionPercentage,
  });

  Map<String, dynamic> toJson() => {
    'dateString': dateString,
    'feedbackText': feedbackText,
    'completionPercentage': completionPercentage,
  };

  factory CoachEvaluation.fromJson(Map<String, dynamic> json) {
    return CoachEvaluation(
      dateString: json['dateString'] ?? '',
      feedbackText: json['feedbackText'] ?? '',
      completionPercentage: (json['completionPercentage'] ?? 0.0).toDouble(),
    );
  }
}
