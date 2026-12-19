class DailyLog {
  final String dateString; // YYYY-MM-DD
  bool morningRoutineLogged;
  bool mentalCheckIn;
  bool spiritualCheckIn;
  bool physicalCheckIn;
  bool recoveryCheckIn;
  int waterCount;
  Map<String, dynamic> customBodyMetrics = {};
  int waterBottles = 0;
  int waterSachets = 0; // Bottles/sachets consumed
  int dumbbellSets = 0;
  int dumbbellRepsPerSet = 0;
  List<dynamic> meals = [];
  int dumbbellReps = 0;
  int squatReps = 0;
  int absReps = 0;
  int pushupReps;
  int handGripReps;
  String? mood;
  
  // Stubs for removed features
  List<dynamic> pomodoroLogs = [];
  int readingMinutes = 0;
  int readingPages = 0;
  bool wokeUp = false;
  String? wakeTimestamp;
  String? get wakeTime => wakeTimestamp;
  set wakeTime(String? v) => wakeTimestamp = v;
  bool slept = false;
  String? sleepTimestamp;
  String? get sleepTime => sleepTimestamp;
  set sleepTime(String? v) => sleepTimestamp = v;
  bool isFastingToday = false;
  bool workCheckIn = false;
  bool dailyEvaluationCompleted = false;

  DailyLog({
    required this.dateString,
    this.morningRoutineLogged = false,
    this.mentalCheckIn = false,
    this.spiritualCheckIn = false,
    this.physicalCheckIn = false,
    this.recoveryCheckIn = false,
    this.waterCount = 0,
    this.pushupReps = 0,
    this.handGripReps = 0,
  });

  bool get isLockedInDay {
    return morningRoutineLogged &&
        mentalCheckIn &&
        spiritualCheckIn &&
        physicalCheckIn;
  }

  int get completedPillarsCount {
    int count = 0;
    if (morningRoutineLogged) count++;
    if (mentalCheckIn) count++;
    if (spiritualCheckIn) count++;
    if (physicalCheckIn) count++;
    return count;
  }

  int countCompletedPillars(List<String> enabledPillars, {bool recoveryClean = false}) {
    int count = 0;
    for (final p in enabledPillars) {
      switch (p.toLowerCase()) {
        case 'focus':
        case 'mental':
          if (mentalCheckIn || readingMinutes > 0 || readingPages > 0 || pomodoroLogs.isNotEmpty) {
            count++;
          }
          break;
        case 'faith':
        case 'spiritual':
          if (spiritualCheckIn) count++;
          break;
        case 'body':
        case 'physical':
          if (physicalCheckIn ||
              pushupReps > 0 ||
              handGripReps > 0 ||
              dumbbellReps > 0 ||
              squatReps > 0 ||
              absReps > 0 ||
              waterCount > 0 ||
              waterBottles > 0 ||
              waterSachets > 0) {
            count++;
          }
          break;
        case 'recovery':
          if (recoveryCheckIn || recoveryClean) count++;
          break;
      }
    }
    return count;
  }

  bool isPillarsCompleted(List<String> enabledPillars, {bool recoveryClean = false}) {
    if (enabledPillars.isEmpty) return false;
    for (final p in enabledPillars) {
      switch (p.toLowerCase()) {
        case 'focus':
        case 'mental':
          final focusDone = mentalCheckIn || readingMinutes > 0 || readingPages > 0 || pomodoroLogs.isNotEmpty;
          if (!focusDone) return false;
          break;
        case 'faith':
        case 'spiritual':
          final faithDone = spiritualCheckIn;
          if (!faithDone) return false;
          break;
        case 'body':
        case 'physical':
          final bodyDone = physicalCheckIn ||
              pushupReps > 0 ||
              handGripReps > 0 ||
              dumbbellReps > 0 ||
              squatReps > 0 ||
              absReps > 0 ||
              waterCount > 0 ||
              waterBottles > 0 ||
              waterSachets > 0;
          if (!bodyDone) return false;
          break;
        case 'recovery':
          if (!(recoveryCheckIn || recoveryClean)) return false;
          break;
      }
    }
    return true;
  }

  int getCompletedCountForPillars(List<String> activePillars) {
    int count = 0;
    for (var p in activePillars) {
      if ((p == 'focus' || p == 'mental') && (mentalCheckIn || readingMinutes > 0 || readingPages > 0 || pomodoroLogs.isNotEmpty)) count++;
      if ((p == 'faith' || p == 'spiritual') && spiritualCheckIn) count++;
      if ((p == 'body' || p == 'physical') && (physicalCheckIn || pushupReps > 0 || handGripReps > 0 || dumbbellReps > 0 || squatReps > 0 || absReps > 0 || waterCount > 0 || waterBottles > 0 || waterSachets > 0)) count++;
      if (p == 'recovery' && recoveryCheckIn) count++;
    }
    return count;
  }

  double get completionPercentage {
    return completedPillarsCount / 4.0;
  }

  Map<String, dynamic> toJson() => {
    'dateString': dateString,
    'morningRoutineLogged': morningRoutineLogged,
    'mentalCheckIn': mentalCheckIn,
    'spiritualCheckIn': spiritualCheckIn,
    'physicalCheckIn': physicalCheckIn,
    'recoveryCheckIn': recoveryCheckIn,
    'waterCount': waterCount,
    'waterBottles': waterBottles,
    'waterSachets': waterSachets,
    'pushupReps': pushupReps,
    'handGripReps': handGripReps,
    'dumbbellSets': dumbbellSets,
    'dumbbellRepsPerSet': dumbbellRepsPerSet,
    'dumbbellReps': dumbbellReps,
    'squatReps': squatReps,
    'absReps': absReps,
    'mood': mood,
    'meals': meals,
    'readingMinutes': readingMinutes,
    'readingPages': readingPages,
    'customBodyMetrics': customBodyMetrics,
    'wokeUp': wokeUp,
    'wakeTimestamp': wakeTimestamp,
    'slept': slept,
    'sleepTimestamp': sleepTimestamp,
    'dailyEvaluationCompleted': dailyEvaluationCompleted,
  };

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    final log = DailyLog(
      dateString: json['dateString'] ?? '',
      morningRoutineLogged: json['morningRoutineLogged'] ?? false,
      mentalCheckIn: json['mentalCheckIn'] ?? false,
      spiritualCheckIn: json['spiritualCheckIn'] ?? false,
      physicalCheckIn: json['physicalCheckIn'] ?? false,
      recoveryCheckIn: json['recoveryCheckIn'] ?? false,
      waterCount: json['waterCount'] ?? 0,
      pushupReps: json['pushupReps'] ?? 0,
      handGripReps: json['handGripReps'] ?? 0,
    );
    log.waterBottles = json['waterBottles'] ?? 0;
    log.waterSachets = json['waterSachets'] ?? 0;
    log.dumbbellSets = json['dumbbellSets'] ?? 0;
    log.dumbbellRepsPerSet = json['dumbbellRepsPerSet'] ?? 0;
    log.dumbbellReps = json['dumbbellReps'] ?? 0;
    log.squatReps = json['squatReps'] ?? 0;
    log.absReps = json['absReps'] ?? 0;
    log.mood = json['mood'];
    log.meals = json['meals'] != null ? List<dynamic>.from(json['meals']) : [];
    log.readingMinutes = json['readingMinutes'] ?? 0;
    log.readingPages = json['readingPages'] ?? 0;
    log.customBodyMetrics = json['customBodyMetrics'] != null ? Map<String, dynamic>.from(json['customBodyMetrics']) : {};
    log.wokeUp = json['wokeUp'] ?? false;
    log.wakeTimestamp = json['wakeTimestamp'];
    log.slept = json['slept'] ?? false;
    log.sleepTimestamp = json['sleepTimestamp'];
    log.dailyEvaluationCompleted = json['dailyEvaluationCompleted'] ?? false;
    return log;
  }
}





