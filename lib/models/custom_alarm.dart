class CustomAlarmItem {
  final String id;
  String title;
  String timeString;
  bool isEnabled;
  String frequency;
  List<String> customDays;
  String? soundPath;
  bool isCutSegment;
  int startOffsetSeconds;
  int endOffsetSeconds;
  String? description;

  CustomAlarmItem({
    required this.id,
    required this.title,
    required this.timeString,
    this.isEnabled = true,
    this.frequency = 'Daily',
    List<String>? customDays,
    this.soundPath,
    this.isCutSegment = false,
    this.startOffsetSeconds = 0,
    this.endOffsetSeconds = 0,
    this.description,
  }) : customDays = customDays ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'timeString': timeString,
    'isEnabled': isEnabled,
    'frequency': frequency,
    'customDays': customDays,
    'soundPath': soundPath,
    'isCutSegment': isCutSegment,
    'startOffsetSeconds': startOffsetSeconds,
    'endOffsetSeconds': endOffsetSeconds,
    'description': description,
  };

  factory CustomAlarmItem.fromJson(Map<String, dynamic> json) => CustomAlarmItem(
    id: json['id'] ?? '',
    title: json['title'] ?? 'Custom Alarm',
    timeString: json['timeString'] ?? '07:00',
    isEnabled: json['isEnabled'] ?? true,
    frequency: json['frequency'] ?? 'Daily',
    customDays: List<String>.from(json['customDays'] ?? []),
    soundPath: json['soundPath'],
    isCutSegment: json['isCutSegment'] ?? false,
    startOffsetSeconds: json['startOffsetSeconds'] ?? 0,
    endOffsetSeconds: json['endOffsetSeconds'] ?? 0,
    description: json['description'],
  );
}

class CustomReminderItem {
  final String id;
  String title;
  String timeString;
  bool isEnabled;
  String frequency;
  List<String> customDays;
  int intervalMinutes;
  String? soundPath;
  String? color;
  String? description;

  CustomReminderItem({
    required this.id,
    required this.title,
    required this.timeString,
    this.isEnabled = true,
    this.frequency = 'Daily',
    List<String>? customDays,
    this.intervalMinutes = 60,
    this.soundPath,
    this.color = 'showerBlue',
    this.description,
  }) : customDays = customDays ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'timeString': timeString,
    'isEnabled': isEnabled,
    'frequency': frequency,
    'customDays': customDays,
    'intervalMinutes': intervalMinutes,
    'soundPath': soundPath,
    'color': color ?? 'showerBlue',
    'description': description,
  };

  factory CustomReminderItem.fromJson(Map<String, dynamic> json) => CustomReminderItem(
    id: json['id'] ?? '',
    title: json['title'] ?? '',
    timeString: json['timeString'] ?? '60m Interval',
    isEnabled: json['isEnabled'] ?? true,
    frequency: json['frequency'] ?? 'Daily',
    customDays: List<String>.from(json['customDays'] ?? []),
    intervalMinutes: json['intervalMinutes'] ?? 60,
    soundPath: json['soundPath'],
    color: json['color'] ?? 'showerBlue',
    description: json['description'],
  );
}

