class ScheduleConfig {
  String wakeTime;       // 07:00 AM
  String prayerTime;     // 11:00 PM
  String familyCheckInTime; // 08:00 PM
  String babeCheckInTime;   // 09:30 PM
  int waterTargetBottles;// 4
  int pushupTarget;      // 100
  int handGripTarget;    // 100
  bool masterNotificationsEnabled;
  bool hourlyPulsesEnabled;
  bool waterRemindersEnabled;
  bool prayerRemindersEnabled;
  bool scheduleAlertsEnabled;
  bool motivationalEnabled;
  String quietHoursStart;// 01:00 AM
  String quietHoursEnd;  // 07:00 AM
  String vibrationTier;  // 'Strong' or 'Standard'
  String recoveryPin;    // Default '2026'
  String accountabilityContactName;
  String accountabilityContactPhone;
  String? wakeAlarmSoundPath;
  String? prayerAlarmSoundPath;
  String? notificationSoundPath;
  double wakeAlarmVolume;
  double prayerAlarmVolume;
  double customAlarmVolume;
  List<Map<String, String>> customScheduleItems;

  // Per-alarm enable flags — false by default so new users hear NO alarm
  // until they explicitly enable each one in Settings → Schedule
  bool wakeAlarmEnabled;
  bool prayerAlarmEnabled;
  bool familyAlarmEnabled;
  bool babeAlarmEnabled;
  bool startupSoundEnabled;

  ScheduleConfig({
    this.wakeTime = '07:00 AM',
    this.prayerTime = '11:00 PM',
    this.familyCheckInTime = '08:00 PM',
    this.babeCheckInTime = '09:30 PM',
    this.waterTargetBottles = 4,
    this.pushupTarget = 100,
    this.handGripTarget = 100,
    this.masterNotificationsEnabled = true,
    this.hourlyPulsesEnabled = true,
    this.waterRemindersEnabled = true,
    this.prayerRemindersEnabled = false,
    this.scheduleAlertsEnabled = true,
    this.motivationalEnabled = false,
    this.quietHoursStart = '01:00 AM',
    this.quietHoursEnd = '07:00 AM',
    this.vibrationTier = 'Strong',
    this.recoveryPin = '2026',
    this.accountabilityContactName = '',
    this.accountabilityContactPhone = '',
    this.wakeAlarmSoundPath,
    this.prayerAlarmSoundPath,
    this.notificationSoundPath,
    this.wakeAlarmVolume = 1.0,
    this.prayerAlarmVolume = 1.0,
    this.customAlarmVolume = 1.0,
    List<Map<String, String>>? customScheduleItems,
    this.wakeAlarmEnabled = false,
    this.prayerAlarmEnabled = false,
    this.familyAlarmEnabled = false,
    this.babeAlarmEnabled = false,
    this.startupSoundEnabled = true,
  }) : customScheduleItems = customScheduleItems ?? [];

  String get sleepTime => prayerTime;
  set sleepTime(String val) => prayerTime = val;

  String? get wakeAudioPath => wakeAlarmSoundPath;  String lockInTime = '09:00 AM';
  
  Map<String, dynamic> toJson() => {
    'wakeTime': wakeTime,
    'prayerTime': prayerTime,
    'familyCheckInTime': familyCheckInTime,
    'babeCheckInTime': babeCheckInTime,
    'waterTargetBottles': waterTargetBottles,
    'pushupTarget': pushupTarget,
    'handGripTarget': handGripTarget,
    'masterNotificationsEnabled': masterNotificationsEnabled,
    'hourlyPulsesEnabled': hourlyPulsesEnabled,
    'waterRemindersEnabled': waterRemindersEnabled,
    'prayerRemindersEnabled': prayerRemindersEnabled,
    'scheduleAlertsEnabled': scheduleAlertsEnabled,
    'motivationalEnabled': motivationalEnabled,
    'quietHoursStart': quietHoursStart,
    'quietHoursEnd': quietHoursEnd,
    'vibrationTier': vibrationTier,
    'recoveryPin': recoveryPin,
    'accountabilityContactName': accountabilityContactName,
    'accountabilityContactPhone': accountabilityContactPhone,
    'wakeAlarmSoundPath': wakeAlarmSoundPath,
    'prayerAlarmSoundPath': prayerAlarmSoundPath,
    'notificationSoundPath': notificationSoundPath,
    'wakeAlarmVolume': wakeAlarmVolume,
    'prayerAlarmVolume': prayerAlarmVolume,
    'customAlarmVolume': customAlarmVolume,
    'customScheduleItems': customScheduleItems,
    'wakeAlarmEnabled': wakeAlarmEnabled,
    'prayerAlarmEnabled': prayerAlarmEnabled,
    'familyAlarmEnabled': familyAlarmEnabled,
    'babeAlarmEnabled': babeAlarmEnabled,
    'startupSoundEnabled': startupSoundEnabled,
  };

  factory ScheduleConfig.fromJson(Map<String, dynamic> json) {
    List<Map<String, String>> parsedCustom = [];
    if (json['customScheduleItems'] != null) {
      for (var item in json['customScheduleItems']) {
        if (item is Map) {
          parsedCustom.add(Map<String, String>.from(item.map((k, v) => MapEntry(k.toString(), v.toString()))));
        }
      }
    }

    return ScheduleConfig(
      wakeTime: json['wakeTime'] ?? '07:00 AM',
      prayerTime: json['prayerTime'] ?? '11:00 PM',
      familyCheckInTime: json['familyCheckInTime'] ?? '08:00 PM',
      babeCheckInTime: json['babeCheckInTime'] ?? '09:30 PM',
      waterTargetBottles: json['waterTargetBottles'] ?? 4,
      pushupTarget: json['pushupTarget'] ?? 100,
      handGripTarget: json['handGripTarget'] ?? 100,
      masterNotificationsEnabled: json['masterNotificationsEnabled'] ?? true,
      hourlyPulsesEnabled: json['hourlyPulsesEnabled'] ?? true,
      waterRemindersEnabled: json['waterRemindersEnabled'] ?? true,
      prayerRemindersEnabled: json['prayerRemindersEnabled'] ?? true,
      scheduleAlertsEnabled: json['scheduleAlertsEnabled'] ?? true,
      motivationalEnabled: json['motivationalEnabled'] ?? true,
      quietHoursStart: json['quietHoursStart'] ?? '01:00 AM',
      quietHoursEnd: json['quietHoursEnd'] ?? '07:00 AM',
      vibrationTier: json['vibrationTier'] ?? 'Strong',
      recoveryPin: json['recoveryPin'] ?? '2026',
      accountabilityContactName: json['accountabilityContactName'] ?? '',
      accountabilityContactPhone: json['accountabilityContactPhone'] ?? '',
      wakeAlarmSoundPath: json['wakeAlarmSoundPath'],
      prayerAlarmSoundPath: json['prayerAlarmSoundPath'],
      notificationSoundPath: json['notificationSoundPath'],
      wakeAlarmVolume: (json['wakeAlarmVolume'] ?? 1.0).toDouble(),
      prayerAlarmVolume: (json['prayerAlarmVolume'] ?? 1.0).toDouble(),
      customAlarmVolume: (json['customAlarmVolume'] ?? 1.0).toDouble(),
      customScheduleItems: parsedCustom,
      // Alarm-enabled flags — default true for existing users who already saved data
      // (backward compat: if key is absent from old JSON, assume alarms were active)
      wakeAlarmEnabled: json['wakeAlarmEnabled'] ?? false,
      prayerAlarmEnabled: json['prayerAlarmEnabled'] ?? false,
      familyAlarmEnabled: json['familyAlarmEnabled'] ?? false,
      babeAlarmEnabled: json['babeAlarmEnabled'] ?? false,
      startupSoundEnabled: json['startupSoundEnabled'] ?? true,
    );
  }
}

