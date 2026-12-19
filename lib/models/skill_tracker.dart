import 'package:flutter/material.dart';

class SkillProgressLog {
  final String dateTimeIso;
  final String journalNote;

  SkillProgressLog({
    required this.dateTimeIso,
    required this.journalNote,
  });

  Map<String, dynamic> toJson() => {
    'dateTimeIso': dateTimeIso,
    'journalNote': journalNote,
  };

  factory SkillProgressLog.fromJson(Map<String, dynamic> json) => SkillProgressLog(
    dateTimeIso: json['dateTimeIso'] ?? '',
    journalNote: json['journalNote'] ?? '',
  );
}

class LearningSkill {
  final String id;
  String name;
  int progressPercent; // cumulative progress (e.g. 0-300+)
  int colorValue;
  String? lastLoggedDate; // YYYY-MM-DD to enforce strict +1% per day limit
  List<SkillProgressLog> logs;

  LearningSkill({
    required this.id,
    required this.name,
    this.progressPercent = 0,
    required this.colorValue,
    this.lastLoggedDate,
    List<SkillProgressLog>? logs,
  }) : logs = logs ?? [];

  Color get color => Color(colorValue);

  /// Level status tag based on cumulative progress:
  /// BEGINNER: < 100%
  /// ADVANCED: 100% - 199% (reached 1st 100%)
  /// EXPERT: 200%+ (reached 2nd 100%)
  String get levelTag {
    if (progressPercent < 100) return 'BEGINNER';
    if (progressPercent < 200) return 'ADVANCED';
    return 'EXPERT';
  }

  Color get levelTagColor {
    if (progressPercent < 100) return const Color(0xFF00E5FF); // Cyber Cyan
    if (progressPercent < 200) return const Color(0xFFFFB300); // Solar Amber
    return const Color(0xFFD500F9); // Electric Neon Purple
  }

  /// Percentage within current 100% cycle for progress bar display
  int get currentCyclePercent {
    if (progressPercent == 0) return 0;
    final rem = progressPercent % 100;
    return (rem == 0 && progressPercent > 0) ? 100 : rem;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'progressPercent': progressPercent,
    'colorValue': colorValue,
    'lastLoggedDate': lastLoggedDate,
    'logs': logs.map((l) => l.toJson()).toList(),
  };

  factory LearningSkill.fromJson(Map<String, dynamic> json) => LearningSkill(
    id: json['id'] ?? '',
    name: json['name'] ?? '',
    progressPercent: json['progressPercent'] ?? 0,
    colorValue: json['colorValue'] ?? 0xFF00E5FF,
    lastLoggedDate: json['lastLoggedDate'],
    logs: (json['logs'] as List<dynamic>? ?? [])
        .map((l) => SkillProgressLog.fromJson(Map<String, dynamic>.from(l)))
        .toList(),
  );

  /// New users always start with an empty list. Skills are added by the user in onboarding or focus screen.
  static List<LearningSkill> defaultSkills() => [];
}
