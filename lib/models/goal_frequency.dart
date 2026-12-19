enum FrequencyType {
  daily,
  intervalDays, // e.g. Every 3 days
  weekly,       // e.g. Every 1 week
  biWeekly,     // Every 2 weeks
  triWeekly,    // Every 3 weeks
  monthly,      // Every 1 month
  biMonthly,    // Every 2 months
  yearly        // Every 1 year
}

class CustomGoalCheck {
  final String id;
  String title;
  FrequencyType frequencyType;
  int intervalValue; // e.g., 3 for 3 days
  bool isCompletedToday;
  String? lastCompletedDate;

  CustomGoalCheck({
    required this.id,
    required this.title,
    this.frequencyType = FrequencyType.daily,
    this.intervalValue = 1,
    this.isCompletedToday = false,
    this.lastCompletedDate,
  });

  String get frequencyLabel {
    switch (frequencyType) {
      case FrequencyType.daily: return 'Daily';
      case FrequencyType.intervalDays: return 'Every $intervalValue Days';
      case FrequencyType.weekly: return 'Weekly';
      case FrequencyType.biWeekly: return 'Bi-Weekly (2w)';
      case FrequencyType.triWeekly: return 'Tri-Weekly (3w)';
      case FrequencyType.monthly: return 'Monthly';
      case FrequencyType.biMonthly: return 'Bi-Monthly (2m)';
      case FrequencyType.yearly: return 'Yearly';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'frequencyType': frequencyType.index,
    'intervalValue': intervalValue,
    'isCompletedToday': isCompletedToday,
    'lastCompletedDate': lastCompletedDate,
  };

  factory CustomGoalCheck.fromJson(Map<String, dynamic> json) => CustomGoalCheck(
    id: json['id'] ?? '',
    title: json['title'] ?? '',
    frequencyType: FrequencyType.values[(json['frequencyType'] ?? 0).clamp(0, FrequencyType.values.length - 1)],
    intervalValue: json['intervalValue'] ?? 1,
    isCompletedToday: json['isCompletedToday'] ?? false,
    lastCompletedDate: json['lastCompletedDate'],
  );
}
