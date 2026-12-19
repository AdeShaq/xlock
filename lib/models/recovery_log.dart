class RecoveryLogEntry {
  final String dateString;
  bool isCleanDay;
  List<String> haltTriggers; // 'Hungry', 'Angry', 'Lonely', 'Tired', 'Stressed', 'Bored'
  String? encryptedNote;
  int urgeSurfsCompleted;
  bool hadSlip;

  RecoveryLogEntry({
    required this.dateString,
    this.isCleanDay = true,
    this.haltTriggers = const [],
    this.encryptedNote,
    this.urgeSurfsCompleted = 0,
    this.hadSlip = false,
  });

  Map<String, dynamic> toJson() => {
    'dateString': dateString,
    'isCleanDay': isCleanDay,
    'haltTriggers': haltTriggers,
    'encryptedNote': encryptedNote,
    'urgeSurfsCompleted': urgeSurfsCompleted,
    'hadSlip': hadSlip,
  };

  factory RecoveryLogEntry.fromJson(Map<String, dynamic> json) {
    return RecoveryLogEntry(
      dateString: json['dateString'] ?? '',
      isCleanDay: json['isCleanDay'] ?? true,
      haltTriggers: List<String>.from(json['haltTriggers'] ?? []),
      encryptedNote: json['encryptedNote'],
      urgeSurfsCompleted: json['urgeSurfsCompleted'] ?? 0,
      hadSlip: json['hadSlip'] ?? false,
    );
  }
}
