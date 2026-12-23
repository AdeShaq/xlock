import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, mergeSort;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:alarm/alarm.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/user_profile.dart';
import '../models/morning_routine.dart';
import '../models/daily_log.dart';
import '../models/prayer_log.dart';
import '../models/recovery_log.dart';
import '../models/schedule_config.dart';
import '../models/vault_file.dart';
import '../models/weekly_report.dart';
import '../models/next_day_todo.dart';
import '../models/book_log.dart';
import '../models/skill_tracker.dart';
import '../models/custom_daily_log.dart';
import '../models/custom_alarm.dart';
import '../models/workout_models.dart';
import '../theme/mood_theme.dart';
import 'backup_crypto.dart';
import 'coaching_engine.dart';

class AppRepository extends ChangeNotifier {
  SharedPreferences? _prefs;
  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  UserProfile profile = UserProfile.defaultUser();
  ScheduleConfig schedule = ScheduleConfig();
  List<MorningRoutineItem> morningRoutine = MorningRoutineItem.defaultItems();
  List<DailyLog> dailyHistory = [];
  List<ScriptureVerse> scriptureBank = ScriptureVerse.getSection8Bank();
  List<SpiritualCheckInEntry> spiritualHistory = [];
  List<RecoveryLogEntry> recoveryHistory = [];
  List<VaultFileItem> vaultFiles = VaultFileItem.defaultVault();

  // Active state
  int currentStreak = 0;
  int spiritualStreak = 0;
  int recoveryCleanStreak = 0;
  bool isFleeAlarmActive = false;
  bool hasSeenOnboarding = false; // Default false so new users see onboarding walkthrough; accessible in settings
  String? _lastCreditedStreakDate;
  String? get lastCreditedStreakDate => _lastCreditedStreakDate;
  Set<String> _creditedStreakDates = {};
  Set<String> get creditedStreakDates => _creditedStreakDates;
  String? _lastActiveWorkoutSplit;
  String? get lastActiveWorkoutSplit => _lastActiveWorkoutSplit;
  void setLastActiveWorkoutSplit(String split) {
    if (split.trim().isNotEmpty) {
      _lastActiveWorkoutSplit = split.trim();
      _prefs?.setString('lastActiveWorkoutSplit', _lastActiveWorkoutSplit!);
    }
  }

  // Custom Workout Routines & Workout History
  List<Map<String, dynamic>> _customWorkoutRoutines = [];
  List<WorkoutSession> _workoutHistory = [];
  List<String> _pinnedWorkoutSplits = [];

  // Active activity modal notifier for post-alarm activity description display
  final ValueNotifier<Map<String, String>?> activeActivityModalNotifier = ValueNotifier<Map<String, String>?>(null);

  // Weekly Reports
  List<WeeklyReport> weeklyReports = [];
  bool _hasUnreadWeeklyReport = false;
  bool get hasUnreadWeeklyReport => _hasUnreadWeeklyReport;

  // Custom User-Defined Pillars ('focus', 'faith', 'body') - 'recovery' disabled by default for new users
  List<String> _enabledPillars = ['focus', 'faith', 'body'];
  List<String> get enabledPillars => List.unmodifiable(_enabledPillars);

  // Recovery Security & Session Lock
  bool _recoveryLockedWithPin = false;
  bool get recoveryLockedWithPin => _recoveryLockedWithPin;
  bool isRecoveryUnlockedSession = false;

  String? _lastActiveDate;
  String? get lastActiveDate => _lastActiveDate;

  String? _lastEvaluationDate;
  String? get lastEvaluationDate => _lastEvaluationDate ?? (todayLog.dailyEvaluationCompleted ? todayString : null);

  Future<void> init({Future<void>? platformServicesReady, bool isBackground = false}) async {
    try {
      _prefs = await SharedPreferences.getInstance();
      await _loadFromStorage(isBackground: isBackground);
      _reconcileStreaks();
    } catch (e) {
      debugPrint('AppRepository init error: $e');
      if (dailyHistory.isEmpty) _initDefaultDailyHistory();
      if (spiritualHistory.isEmpty) spiritualHistory = [_createTodaySpiritualLog()];
      if (recoveryHistory.isEmpty) _initDefaultRecoveryHistory();
    } finally {
      _isLoaded = true;
      checkDayTransition();
      notifyListeners();
    }
  }

  Future<void> _loadFromStorage({bool isBackground = false}) async {
    final prefs = _prefs;
    if (prefs == null) return;
    hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
    currentStreak = prefs.getInt('currentStreak') ?? 0;
    spiritualStreak = prefs.getInt('spiritualStreak') ?? 0;
    recoveryCleanStreak = prefs.getInt('recoveryCleanStreak') ?? 0;
    _lastEvaluationDate = prefs.getString('lastEvaluationDate');
    _lastActiveDate = prefs.getString('lastActiveDate');
    _lastCreditedStreakDate = prefs.getString('lastCreditedStreakDate');
    final creditedList = prefs.getStringList('creditedStreakDates');
    if (creditedList != null) {
      _creditedStreakDates = creditedList.toSet();
    }
    _lastActiveWorkoutSplit = prefs.getString('lastActiveWorkoutSplit');

    // Load profile
    final profileJson = prefs.getString('profile');
    if (profileJson != null) {
      try {
        profile = UserProfile.fromJson(jsonDecode(profileJson));
      } catch (_) {
        profile = UserProfile.defaultUser();
      }
    } else {
      profile = UserProfile.defaultUser();
    }

    // Load schedule config
    final scheduleJson = prefs.getString('schedule');
    if (scheduleJson != null) {
      try {
        schedule = ScheduleConfig.fromJson(jsonDecode(scheduleJson));
      } catch (_) {
        schedule = ScheduleConfig();
      }
    } else {
      schedule = ScheduleConfig();
    }

    // Load morning routine
    final routineJson = prefs.getString('morningRoutine');
    if (routineJson != null) {
      try {
        final list = (jsonDecode(routineJson) as List)
            .map((item) => MorningRoutineItem.fromJson(item))
            .toList();
        morningRoutine = list;
      } catch (_) {
        morningRoutine = MorningRoutineItem.defaultItems();
      }
    } else {
      morningRoutine = MorningRoutineItem.defaultItems();
    }

    // Load daily history
    final historyJson = prefs.getString('dailyHistory');
    if (historyJson != null) {
      try {
        dailyHistory = (jsonDecode(historyJson) as List)
            .map((item) => DailyLog.fromJson(item))
            .toList();
      } catch (_) {
        _initDefaultDailyHistory();
      }
    } else {
      _initDefaultDailyHistory();
    }

    scriptureBank = ScriptureVerse.getSection8Bank();

    // Load vault files
    final vaultJson = prefs.getString('vaultFiles');
    if (vaultJson != null) {
      try {
        vaultFiles = (jsonDecode(vaultJson) as List)
            .map((item) => VaultFileItem.fromJson(item))
            .toList();
      } catch (_) {
        vaultFiles = VaultFileItem.defaultVault();
      }
    } else {
      vaultFiles = VaultFileItem.defaultVault();
    }

    // Load spiritual checkins
    final spiritualJson = prefs.getString('spiritualHistory');
    if (spiritualJson != null) {
      try {
        spiritualHistory = (jsonDecode(spiritualJson) as List)
            .map((item) => SpiritualCheckInEntry.fromJson(item))
            .toList();
      } catch (_) {
        spiritualHistory = [_createTodaySpiritualLog()];
      }
    } else {
      spiritualHistory = [_createTodaySpiritualLog()];
    }

    // Load recovery logs
    final recoveryJson = prefs.getString('recoveryHistory');
    if (recoveryJson != null) {
      try {
        recoveryHistory = (jsonDecode(recoveryJson) as List)
            .map((item) => RecoveryLogEntry.fromJson(item))
            .toList();
      } catch (_) {
        _initDefaultRecoveryHistory();
      }
    } else {
      _initDefaultRecoveryHistory();
    }

    // Phase 2/3 additions
    final nextDayTodosJson = prefs.getString('nextDayTodos');
    if (nextDayTodosJson != null) {
      try {
        _nextDayTodos = (jsonDecode(nextDayTodosJson) as List)
            .map((item) => item is NextDayToDoList ? item : NextDayToDoList.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } catch (_) {}
    }

    final customLogsJson = prefs.getString('customDailyLogs');
    if (customLogsJson != null) {
      try {
        _customDailyLogs = (jsonDecode(customLogsJson) as List)
            .map((item) => item is CustomDailyLog ? item : CustomDailyLog.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } catch (_) {}
    }

    final bookTrackerJson = prefs.getString('bookTracker');
    if (bookTrackerJson != null) {
      try {
        _bookTracker = BookTracker.fromJson(jsonDecode(bookTrackerJson));
      } catch (_) {}
    }

    final completedBooksJson = prefs.getString('completedBooks');
    if (completedBooksJson != null) {
      try {
        _completedBooks = (jsonDecode(completedBooksJson) as List)
            .map((item) => CompletedBook.fromJson(item))
            .toList();
      } catch (_) {}
    }

    final customExtraJson = prefs.getString('customExtraMetrics');
    if (customExtraJson != null) {
      try {
        _customExtraMetrics = List<Map<String, dynamic>>.from(jsonDecode(customExtraJson));
      } catch (_) {}
    }

    final customAlarmsJson = prefs.getString('customAlarms');
    if (customAlarmsJson != null) {
      try {
        _customAlarms = (jsonDecode(customAlarmsJson) as List)
            .map((item) => CustomAlarmItem.fromJson(item))
            .toList();
      } catch (_) {}
    }

    final customRemindersJson = prefs.getString('customReminders');
    if (customRemindersJson != null) {
      try {
        _customReminders = (jsonDecode(customRemindersJson) as List)
            .map((item) => CustomReminderItem.fromJson(item))
            .toList();
      } catch (_) {}
    }

    final completedScheduleJson = prefs.getString('completedScheduleItemsByDate');
    if (completedScheduleJson != null) {
      try {
        final decoded = jsonDecode(completedScheduleJson) as Map<String, dynamic>;
        _completedScheduleItemsByDate = decoded.map(
          (k, v) => MapEntry(k, (v as List).map((e) => e.toString()).toList()),
        );
      } catch (_) {}
    }

    final deletedScheduleJson = prefs.getString('deletedScheduleItemsByDate');
    if (deletedScheduleJson != null) {
      try {
        final decoded = jsonDecode(deletedScheduleJson) as Map<String, dynamic>;
        _deletedScheduleItemsByDate = decoded.map(
          (k, v) => MapEntry(k, (v as List).map((e) => e.toString()).toList()),
        );
      } catch (_) {}
    }

    final foodHistoryJson = prefs.getString('foodHistory');
    if (foodHistoryJson != null) {
      try {
        _foodHistory = List<Map<String, dynamic>>.from(jsonDecode(foodHistoryJson));
      } catch (_) {}
    }

    final userBooksJson = prefs.getString('userBooks');
    if (userBooksJson != null) {
      try {
        _userBooks = List<Map<String, dynamic>>.from(jsonDecode(userBooksJson));
      } catch (_) {}
    }

    final skillsJson = prefs.getString('learningSkills');
    if (skillsJson != null) {
      try {
        _learningSkills = (jsonDecode(skillsJson) as List)
            .map((item) => LearningSkill(
                  id: item['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
                  name: item['name'] ?? '',
                  progressPercent: item['progressPercent'] ?? 0,
                  colorValue: item['colorValue'] ?? const Color(0xFF00E5FF).value,
                  lastLoggedDate: item['lastLoggedDate'],
                  logs: item['logs'] != null
                      ? (item['logs'] as List).map((l) => SkillProgressLog.fromJson(Map<String, dynamic>.from(l))).toList()
                      : [],
                ))
            .toList();
      } catch (_) {}
    }

    _hideQuickSuggestions = prefs.getBool('hideQuickSuggestions') ?? false;

    // Load custom user pillars (recovery disabled by default for new users)
    final savedPillars = prefs.getStringList('enabledPillars');
    if (savedPillars != null && savedPillars.isNotEmpty) {
      _enabledPillars = savedPillars;
    } else {
      _enabledPillars = ['focus', 'faith', 'body'];
    }

    // Load custom workout routines
    final routinesJson = prefs.getString('customWorkoutRoutines');
    if (routinesJson != null) {
      try {
        _customWorkoutRoutines = (jsonDecode(routinesJson) as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      } catch (_) {}
    }

    // Load workout history
    final workoutHistoryJson = prefs.getString('workoutHistory');
    if (workoutHistoryJson != null) {
      try {
        _workoutHistory = (jsonDecode(workoutHistoryJson) as List)
            .map((item) => WorkoutSession.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
      } catch (_) {}
    }

    _pinnedWorkoutSplits = prefs.getStringList('pinnedWorkoutSplits') ?? [];

    _todaySelectedSkillIds = prefs.getStringList('todaySelectedSkillIds') ?? [];

    final scheduleOrderJson = prefs.getString('scheduleCustomOrder');
    if (scheduleOrderJson != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(scheduleOrderJson);
        _scheduleCustomOrder = decoded.map((k, v) => MapEntry(k, List<String>.from(v)));
      } catch (_) {}
    }

    // Load recovery security
    _recoveryLockedWithPin = prefs.getBool('recoveryLockedWithPin') ?? false;

    // Load weekly reports
    _hasUnreadWeeklyReport = prefs.getBool('hasUnreadWeeklyReport') ?? false;
    final weeklyReportsJson = prefs.getString('weeklyReports');
    if (weeklyReportsJson != null) {
      try {
        weeklyReports = (jsonDecode(weeklyReportsJson) as List)
            .map((item) => WeeklyReport.fromJson(item))
            .toList();
      } catch (_) {}
    }

    // One-time migration to clean mock data from today's log so user has a real testing state
    final bool streakCleaned = prefs.getBool('streak_v3_clean') ?? false;
    if (!streakCleaned) {
      final todayIndex = dailyHistory.indexWhere((l) => l.dateString == todayString);
      if (todayIndex != -1) {
        final t = dailyHistory[todayIndex];
        if (t.pushupReps >= 80 && t.handGripReps >= 80) {
          t.pushupReps = 0;
          t.handGripReps = 0;
          t.waterCount = 0;
          t.waterBottles = 0;
          t.waterSachets = 0;
          t.mentalCheckIn = false;
          t.spiritualCheckIn = false;
          t.physicalCheckIn = false;
          t.recoveryCheckIn = false;
        }
      }
      if (currentStreak == 4) {
        currentStreak = 0;
      }
      await prefs.setBool('streak_v3_clean', true);
    }

    // One-time migration v4 to completely purge demo data for clean user state
    final bool demoPurgedV4 = prefs.getBool('demo_data_purged_v4') ?? false;
    if (!demoPurgedV4) {
      if (recoveryCleanStreak == 234) {
        recoveryCleanStreak = 0;
      }
      if (spiritualStreak == 12) {
        spiritualStreak = 0;
      }
      // Purge fake 30 days history from previous demo seeder
      dailyHistory.removeWhere((log) {
        if (log.dateString == todayString) return false;
        final hasMockPushups = log.pushupReps >= 40 && log.pushupReps <= 85;
        final hasMockGrips = log.handGripReps >= 60 && log.handGripReps <= 90;
        return hasMockPushups && hasMockGrips;
      });
      // Purge fake recovery entries
      recoveryHistory.removeWhere((r) => 
        r.encryptedNote?.contains('Urge surf breathing for 3 minutes') == true ||
        (r.haltTriggers.contains('Tired') && r.haltTriggers.contains('Stressed'))
      );
      if (recoveryHistory.length >= 13) {
        recoveryHistory = [];
      }
      spiritualHistory.removeWhere((s) => s.notes?.contains('Psalm 5:3') == true);
      await prefs.setBool('demo_data_purged_v4', true);
      await _saveAll();
    }

    // Sync all alarms, reminders, hydration, and pillar nudges with device
    if (!isBackground) {
      try {
        syncAllAlarmsAndReminders();
      } catch (_) {}
    }
  }

  void checkDayTransition() {
    final today = todayString;
    if (_lastActiveDate == null) {
      _lastActiveDate = today;
      _prefs?.setString('lastActiveDate', today);
      _reconcileStreaks();
      return;
    }

    if (_lastActiveDate == today) {
      _reconcileStreaks();
      return;
    }

    try {
      final lastDt = DateTime.parse(_lastActiveDate!);
      final currDt = DateTime.parse(today);
      final diff = currDt.difference(lastDt).inDays;

      if (diff >= 1) {
        final lastActiveLog = dailyHistory.firstWhere(
          (l) => l.dateString == _lastActiveDate,
          orElse: () => DailyLog(dateString: _lastActiveDate!),
        );

        final recoveryClean = recoveryHistory.any(
          (r) => r.dateString == _lastActiveDate && r.isCleanDay,
        );

        final bool wasLastActiveDone = lastActiveLog.isPillarsCompleted(
          _enabledPillars,
          recoveryClean: recoveryClean,
        );

        if (wasLastActiveDone && _enabledPillars.isNotEmpty && !_creditedStreakDates.contains(_lastActiveDate)) {
          _creditedStreakDates.add(_lastActiveDate!);
          currentStreak = _creditedStreakDates.length > currentStreak ? _creditedStreakDates.length : (currentStreak + 1);
          _lastCreditedStreakDate = _lastActiveDate;
          _prefs?.setString('lastCreditedStreakDate', _lastActiveDate!);
          debugPrint('Day transition success: streak increased to $currentStreak for $_lastActiveDate');
        } else {
          debugPrint('Day transition: streak preserved at $currentStreak (never reset or subtracted)');
        }
      }
    } catch (e) {
      debugPrint('checkDayTransition error: $e');
    }

    for (final item in morningRoutine) {
      item.isCompleted = false;
      item.currentReps = 0;
    }
    if (_bookTracker.lastReadDate != today) {
      _bookTracker.isCompletedToday = false;
      _bookTracker.todayMinutesRead = 0;
      _bookTracker.todayPagesRead = 0;
    }

    _lastActiveDate = today;
    _prefs?.setString('lastActiveDate', today);
    _reconcileStreaks();
    _saveAll();
  }

  bool _isReconciling = false;
  void _reconcileStreaks() {
    if (_isReconciling) return;
    _isReconciling = true;
    try {
      bool changed = false;
      for (final log in dailyHistory) {
        if (log.dateString == todayString) continue;
        final recoveryClean = recoveryHistory.any(
          (r) => r.dateString == log.dateString && r.isCleanDay,
        );
        final isDone = log.isPillarsCompleted(_enabledPillars, recoveryClean: recoveryClean);
        if (isDone && _enabledPillars.isNotEmpty) {
          if (!_creditedStreakDates.contains(log.dateString)) {
            _creditedStreakDates.add(log.dateString);
            changed = true;
          }
        }
      }

      if (_enabledPillars.isNotEmpty && isTodayFullyCompleted) {
        if (!_creditedStreakDates.contains(todayString)) {
          _creditedStreakDates.add(todayString);
          changed = true;
        }
      }

      if (_creditedStreakDates.length > currentStreak) {
        currentStreak = _creditedStreakDates.length;
        changed = true;
      }

      if (changed) {
        _prefs?.setStringList('creditedStreakDates', _creditedStreakDates.toList());
        _prefs?.setInt('currentStreak', currentStreak);
      }
    } catch (e) {
      debugPrint('_reconcileStreaks error: $e');
    } finally {
      _isReconciling = false;
    }
  }

  bool _isCheckingCompletion = false;
  void _checkAndCreditTodayCompletion() {
    if (_isCheckingCompletion) return;
    _isCheckingCompletion = true;
    try {
      if (_enabledPillars.isNotEmpty && isTodayFullyCompleted) {
        if (!_creditedStreakDates.contains(todayString)) {
          _creditedStreakDates.add(todayString);
          if (_creditedStreakDates.length > currentStreak) {
            currentStreak = _creditedStreakDates.length;
          }
          _lastCreditedStreakDate = todayString;
        }
      }
    } catch (e) {
      debugPrint('_checkAndCreditTodayCompletion error: $e');
    } finally {
      _isCheckingCompletion = false;
    }
  }

  void _initDefaultDailyHistory() {
    dailyHistory = [];
  }

  void _initDefaultRecoveryHistory() {
    recoveryHistory = [];
  }

  SpiritualCheckInEntry _createTodaySpiritualLog() {
    return SpiritualCheckInEntry(
      dateString: todayString,
      spokenToGod: false,
      reallyConnected: false,
      closenessStatus: 'closer',
      notes: null,
    );
  }

  String get todayString => _formatDate(DateTime.now());

  String _formatDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  DailyLog get todayLog {
    final today = todayString;
    for (int i = 0; i < dailyHistory.length; i++) {
      if (dailyHistory[i].dateString == today) {
        return dailyHistory[i];
      }
    }
    final log = DailyLog(
      dateString: today,
      morningRoutineLogged: false,
      mentalCheckIn: false,
      spiritualCheckIn: false,
      physicalCheckIn: false,
      recoveryCheckIn: false,
      waterCount: 0,
      pushupReps: 0,
      handGripReps: 0,
    );
    dailyHistory.add(log);
    return log;
  }

  DailyLog getDailyLogForDate(String dateStr) {
    for (int i = 0; i < dailyHistory.length; i++) {
      if (dailyHistory[i].dateString == dateStr) {
        return dailyHistory[i];
      }
    }
    if (dateStr == todayString) {
      return todayLog;
    }
    final newLog = DailyLog(dateString: dateStr);
    dailyHistory.add(newLog);
    return newLog;
  }

  Future<void> _saveAll() async {
    _checkAndCreditTodayCompletion();
    if (_prefs == null) {
      try {
        _prefs = await SharedPreferences.getInstance();
      } catch (_) {}
    }
    final prefs = _prefs;
    if (prefs == null) return;

    await prefs.setBool('hasSeenOnboarding', hasSeenOnboarding);
    await prefs.setInt('currentStreak', currentStreak);
    await prefs.setInt('spiritualStreak', spiritualStreak);
    await prefs.setInt('recoveryCleanStreak', recoveryCleanStreak);
    await prefs.setString('profile', jsonEncode(profile.toJson()));
    await prefs.setString('schedule', jsonEncode(schedule.toJson()));
    await prefs.setString('morningRoutine', jsonEncode(morningRoutine.map((i) => i.toJson()).toList()));
    await prefs.setString('dailyHistory', jsonEncode(dailyHistory.map((l) => l.toJson()).toList()));
    await prefs.setString('vaultFiles', jsonEncode(vaultFiles.map((v) => v.toJson()).toList()));
    await prefs.setString('spiritualHistory', jsonEncode(spiritualHistory.map((s) => s.toJson()).toList()));
    await prefs.setString('recoveryHistory', jsonEncode(recoveryHistory.map((r) => r.toJson()).toList()));
    if (_lastEvaluationDate != null) {
      await prefs.setString('lastEvaluationDate', _lastEvaluationDate!);
    }
    if (_lastActiveDate != null) {
      await prefs.setString('lastActiveDate', _lastActiveDate!);
    }
    if (_lastCreditedStreakDate != null) {
      await prefs.setString('lastCreditedStreakDate', _lastCreditedStreakDate!);
    }
    await prefs.setStringList('creditedStreakDates', _creditedStreakDates.toList());
    if (_lastActiveWorkoutSplit != null) {
      await prefs.setString('lastActiveWorkoutSplit', _lastActiveWorkoutSplit!);
    }
    
    // Phase 2 & 3 Additions
    await prefs.setString('nextDayTodos', jsonEncode(_nextDayTodos.map((t) => t.toJson()).toList()));
    await prefs.setString('customDailyLogs', jsonEncode(_customDailyLogs.map((l) => l.toJson()).toList()));
    await prefs.setString('bookTracker', jsonEncode(_bookTracker.toJson()));
    await prefs.setString('completedBooks', jsonEncode(_completedBooks.map((b) => b.toJson()).toList()));
    await prefs.setString('customExtraMetrics', jsonEncode(_customExtraMetrics));
    await prefs.setString('customAlarms', jsonEncode(_customAlarms.map((a) => a.toJson()).toList()));
    await prefs.setString('customReminders', jsonEncode(_customReminders.map((r) => r.toJson()).toList()));
    await prefs.setString('foodHistory', jsonEncode(_foodHistory));
    await prefs.setString('userBooks', jsonEncode(_userBooks));
    await prefs.setString('learningSkills', jsonEncode(_learningSkills.map((s) => {
      'id': s.id,
      'name': s.name,
      'progressPercent': s.progressPercent,
      'colorValue': s.colorValue,
      'lastLoggedDate': s.lastLoggedDate,
      'logs': s.logs.map((l) => l.toJson()).toList(),
    }).toList()));
    await prefs.setBool('hideQuickSuggestions', _hideQuickSuggestions);
    await prefs.setStringList('enabledPillars', _enabledPillars);
    await prefs.setBool('recoveryLockedWithPin', _recoveryLockedWithPin);
    await prefs.setBool('hasUnreadWeeklyReport', _hasUnreadWeeklyReport);
    await prefs.setString('weeklyReports', jsonEncode(weeklyReports.map((w) => w.toJson()).toList()));
    await prefs.setString('completedScheduleItemsByDate', jsonEncode(_completedScheduleItemsByDate));
    await prefs.setString('deletedScheduleItemsByDate', jsonEncode(_deletedScheduleItemsByDate));
    await prefs.setBool('hasSeenOnboarding', hasSeenOnboarding);
    await prefs.setString('customWorkoutRoutines', jsonEncode(_customWorkoutRoutines));
    await prefs.setStringList('pinnedWorkoutSplits', _pinnedWorkoutSplits);
    await prefs.setString('workoutHistory', jsonEncode(_workoutHistory.map((s) => s.toJson()).toList()));
    await prefs.setStringList('todaySelectedSkillIds', _todaySelectedSkillIds);
    await prefs.setString('scheduleCustomOrder', jsonEncode(_scheduleCustomOrder));
    
    notifyListeners();
  }

  Future<void> saveAll() => _saveAll();

  void markOnboardingComplete() {
    hasSeenOnboarding = true;
    _prefs?.setBool('hasSeenOnboarding', true);
    _saveAll();
    notifyListeners();
  }

  // Routine Actions
  void toggleMorningRoutineItem(String id) {
    final index = morningRoutine.indexWhere((i) => i.id == id);
    if (index != -1) {
      morningRoutine[index].isCompleted = !morningRoutine[index].isCompleted;
      final completedCount = morningRoutine.where((i) => i.isCompleted).length;
      if (completedCount >= 5) {
        todayLog.morningRoutineLogged = true;
      }
      _saveAll();
    }
  }

  void incrementPushups(int delta) {
    MorningRoutineItem? pushupItem;
    for (final i in morningRoutine) {
      if (i.id == 'pushups') {
        pushupItem = i;
        break;
      }
    }
    if (pushupItem != null) {
      pushupItem.currentReps = (pushupItem.currentReps + delta).clamp(0, 500);
      if (pushupItem.currentReps >= pushupItem.targetReps) {
        pushupItem.isCompleted = true;
      }
      todayLog.pushupReps = pushupItem.currentReps;
    } else {
      todayLog.pushupReps = (todayLog.pushupReps + delta).clamp(0, 500);
    }
    todayLog.physicalCheckIn = true;
    _saveAll();
  }

  void incrementHandGrips(int delta) {
    MorningRoutineItem? gripItem;
    for (final i in morningRoutine) {
      if (i.id == 'hand_grips') {
        gripItem = i;
        break;
      }
    }
    if (gripItem != null) {
      gripItem.currentReps = (gripItem.currentReps + delta).clamp(0, 500);
      if (gripItem.currentReps >= gripItem.targetReps) {
        gripItem.isCompleted = true;
      }
      todayLog.handGripReps = gripItem.currentReps;
    } else {
      todayLog.handGripReps = (todayLog.handGripReps + delta).clamp(0, 500);
    }
    todayLog.physicalCheckIn = true;
    _saveAll();
  }

  void addWater(int amount) {
    todayLog.waterCount = (todayLog.waterCount + amount).clamp(0, 15);
    _saveAll();
  }

  // Pillar Check-ins
  void logMentalFocusSession() {
    todayLog.mentalCheckIn = true;
    _saveAll();
  }

  void logSpiritualCheckIn({
    bool spoken = true,
    bool connected = true,
    String closeness = 'closer',
    String? obstacle,
    String? notes,
    String? spokenText,
    String? heardText,
  }) {
    todayLog.spiritualCheckIn = true;
    SpiritualCheckInEntry? entry;
    for (final e in spiritualHistory) {
      if (e.dateString == todayString) {
        entry = e;
        break;
      }
    }
    if (entry != null) {
      entry.spokenToGod = spoken;
      entry.reallyConnected = connected;
      entry.closenessStatus = closeness;
      entry.preventingObstacle = obstacle;
      entry.notes = notes;
      if (spokenText != null) entry.spokenText = spokenText;
      if (heardText != null) entry.heardText = heardText;
    } else {
      spiritualHistory.add(SpiritualCheckInEntry(
        dateString: todayString,
        spokenToGod: spoken,
        reallyConnected: connected,
        closenessStatus: closeness,
        preventingObstacle: obstacle,
        notes: notes,
        spokenText: spokenText,
        heardText: heardText,
      ));
    }
    spiritualStreak = getSpiritualStreak();
    if (spiritualStreak == 0) spiritualStreak = 1;
    _saveAll();
    notifyListeners();
  }

  void addVaultFile(String name, String type, String tag, String size) {
    vaultFiles.insert(0, VaultFileItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      typeString: type,
      tag: tag,
      sizeString: size,
      dateAdded: _formatDate(DateTime.now()),
    ));
    _saveAll();
  }

  void deleteVaultFile(VaultFileItem file) {
    vaultFiles.removeWhere((f) => f.id == file.id || (f.name == file.name && f.dateAdded == file.dateAdded));
    _saveAll();
    notifyListeners();
  }

  // Recovery Actions
  void logRecoveryDay({required bool clean, List<String> triggers = const [], String? note}) {
    todayLog.recoveryCheckIn = clean;
    if (clean) {
      recoveryCleanStreak = (recoveryCleanStreak + 1).clamp(1, 99999);
    } else {
      // Slip logged as data, not verdict
      recoveryCleanStreak = 0;
    }
    try {
      final entry = recoveryHistory.firstWhere((e) => e.dateString == todayString);
      entry.isCleanDay = clean;
      entry.haltTriggers = triggers;
      entry.encryptedNote = note;
      entry.hadSlip = !clean;
    } catch (_) {
      recoveryHistory.insert(0, RecoveryLogEntry(
        dateString: todayString,
        isCleanDay: clean,
        haltTriggers: triggers,
        encryptedNote: note,
        hadSlip: !clean,
      ));
    }
    _saveAll();
    notifyListeners();
  }

  void triggerUrgeSurf() {
    try {
      final entry = recoveryHistory.firstWhere((e) => e.dateString == todayString);
      entry.urgeSurfsCompleted++;
    } catch (_) {
      recoveryHistory.insert(0, RecoveryLogEntry(
        dateString: todayString,
        urgeSurfsCompleted: 1,
      ));
    }
    _saveAll();
  }

  void triggerFleeAlarm(bool active) {
    isFleeAlarmActive = active;
    notifyListeners();
  }

  // Backup and Restore
  Future<String> exportEncryptedBackup(String passphrase) {
    final map = {
      'version': '4.0',
      'owner': profile.name,
      'exportDate': DateTime.now().toIso8601String(),
      'currentStreak': currentStreak,
      'spiritualStreak': spiritualStreak,
      'recoveryCleanStreak': recoveryCleanStreak,
      'profile': profile.toJson(),
      'schedule': schedule.toJson(),
      'morningRoutine': morningRoutine.map((i) => i.toJson()).toList(),
      'creditedStreakDates': _creditedStreakDates.toList(),
      'enabledPillars': _enabledPillars,
      'recoveryLockedWithPin': _recoveryLockedWithPin,
      'hideQuickSuggestions': _hideQuickSuggestions,
      'spiritualHistory': spiritualHistory.map((s) => s.toJson()).toList(),
      'nextDayTodos': _nextDayTodos.map((t) => t.toJson()).toList(),
      'customDailyLogs': _customDailyLogs.map((l) => l.toJson()).toList(),
      'weeklyReports': weeklyReports.map((w) => w.toJson()).toList(),
      'customAlarms': _customAlarms.map((a) => a.toJson()).toList(),
      'customReminders': _customReminders.map((r) => r.toJson()).toList(),
      'completedScheduleItemsByDate': _completedScheduleItemsByDate,
      'deletedScheduleItemsByDate': _deletedScheduleItemsByDate,
      'scheduleCustomOrder': _scheduleCustomOrder,
      'foodHistory': _foodHistory,
      'customExtraMetrics': _customExtraMetrics,
      'customWorkoutRoutines': _customWorkoutRoutines,
      'pinnedWorkoutSplits': _pinnedWorkoutSplits,
      'lastActiveWorkoutSplit': _lastActiveWorkoutSplit,
      'workoutHistory': _workoutHistory.map((s) => s.toJson()).toList(),
      'bookTracker': _bookTracker.toJson(),
      'completedBooks': _completedBooks.map((b) => b.toJson()).toList(),
      'userBooks': _userBooks,
      'learningSkills': _learningSkills.map((s) => s.toJson()).toList(),
      'todaySelectedSkillIds': _todaySelectedSkillIds,
      'dailyHistory': dailyHistory.map((d) => d.toJson()).toList(),
      'vaultFiles': vaultFiles.map((v) => v.toJson()).toList(),
      'recoveryHistory': recoveryHistory.map((r) => r.toJson()).toList(),
    };
    return BackupCrypto.encrypt(jsonEncode(map), passphrase);
  }

  /// Takes the backup's plain JSON. Encrypted files go through [BackupCrypto.decrypt] first.
  bool restoreFromBackupJson(String jsonStr) {
    try {
      final map = jsonDecode(jsonStr);
      if (map['version'] != '4.0') return false;

      // Read everything before changing anything, so a damaged file has no effect.
      List<T>? readList<T>(String key, T Function(Map<String, dynamic>) fromJson) =>
          (map[key] as List?)?.map((item) => fromJson(item as Map<String, dynamic>)).toList();
      final int newCurrentStreak = map['currentStreak'] ?? currentStreak;
      final int newSpiritualStreak = map['spiritualStreak'] ?? spiritualStreak;
      final int newRecoveryStreak = map['recoveryCleanStreak'] ?? recoveryCleanStreak;
      final newProfile = map['profile'] != null ? UserProfile.fromJson(map['profile']) : profile;
      final newSchedule = map['schedule'] != null ? ScheduleConfig.fromJson(map['schedule']) : schedule;
      final newRoutine = readList('morningRoutine', MorningRoutineItem.fromJson) ?? morningRoutine;
      final backupDays = readList('dailyHistory', DailyLog.fromJson) ?? [];
      final backupRecovery = readList('recoveryHistory', RecoveryLogEntry.fromJson) ?? [];
      final backupVault = readList('vaultFiles', VaultFileItem.fromJson) ?? [];
      Map<String, List<String>> readDates(String key) => ((map[key] as Map?) ?? {})
          .map((date, ids) => MapEntry(date as String, List<String>.from(ids as List)));
      List<String>? readStrings(String key) => map[key] == null ? null : List<String>.from(map[key] as List);
      Map<String, dynamic> asMap(Map<String, dynamic> item) => item;
      final backupCreditedDates = readStrings('creditedStreakDates') ?? [];
      final newPillars = readStrings('enabledPillars') ?? [];
      final bool newRecoveryLocked = map['recoveryLockedWithPin'] ?? _recoveryLockedWithPin;
      final bool newHideSuggestions = map['hideQuickSuggestions'] ?? _hideQuickSuggestions;
      final backupSpiritual = readList('spiritualHistory', SpiritualCheckInEntry.fromJson) ?? [];
      final backupTodos = readList<dynamic>('nextDayTodos', NextDayToDoList.fromJson) ?? [];
      final backupCustomLogs = readList<dynamic>('customDailyLogs', CustomDailyLog.fromJson) ?? [];
      final backupReports = readList('weeklyReports', WeeklyReport.fromJson) ?? [];
      final backupAlarms = readList('customAlarms', CustomAlarmItem.fromJson) ?? [];
      final backupReminders = readList('customReminders', CustomReminderItem.fromJson) ?? [];
      final backupCompletedItems = readDates('completedScheduleItemsByDate');
      final backupDeletedItems = readDates('deletedScheduleItemsByDate');
      final backupOrder = readDates('scheduleCustomOrder');
      final backupFood = readList('foodHistory', asMap) ?? [];
      final backupMetrics = readList('customExtraMetrics', asMap) ?? [];
      final backupRoutines = readList('customWorkoutRoutines', asMap) ?? [];
      final newPinnedSplits = readStrings('pinnedWorkoutSplits') ?? _pinnedWorkoutSplits;
      final String? newActiveSplit = map['lastActiveWorkoutSplit'] ?? _lastActiveWorkoutSplit;
      final backupWorkouts = readList('workoutHistory', WorkoutSession.fromJson) ?? [];
      final newBookTracker = map['bookTracker'] != null ? BookTracker.fromJson(map['bookTracker']) : _bookTracker;
      final backupCompletedBooks = readList('completedBooks', CompletedBook.fromJson) ?? [];
      final backupBooks = readList('userBooks', asMap) ?? [];
      final backupSkills = readList('learningSkills', LearningSkill.fromJson) ?? [];
      final newSelectedSkills = readStrings('todaySelectedSkillIds') ?? _todaySelectedSkillIds;
      final isFromToday = map['exportDate']?.toString().startsWith(todayString) ?? false;

      currentStreak = newCurrentStreak;
      spiritualStreak = newSpiritualStreak;
      recoveryCleanStreak = newRecoveryStreak;
      profile = newProfile;
      schedule = newSchedule;
      morningRoutine = newRoutine;
      if (map['morningRoutine'] != null && !isFromToday) {
        // Another day's ticks and reps don't count for today.
        for (final item in morningRoutine) {
          item.isCompleted = false;
          item.currentReps = 0;
        }
      }
      // The backup wins for days and files it contains; anything else on this device stays.
      dailyHistory = _mergeBackup(backupDays, dailyHistory, (d) => d.dateString)
        ..sort((a, b) => a.dateString.compareTo(b.dateString));
      recoveryHistory = _mergeBackup(backupRecovery, recoveryHistory, (r) => r.dateString)
        ..sort((a, b) => b.dateString.compareTo(a.dateString));
      vaultFiles = _mergeBackup(backupVault, vaultFiles, (v) => v.id);

      _creditedStreakDates = {..._creditedStreakDates, ...backupCreditedDates};
      if (newPillars.isNotEmpty) _enabledPillars = newPillars;
      _recoveryLockedWithPin = newRecoveryLocked;
      _hideQuickSuggestions = newHideSuggestions;
      spiritualHistory = _mergeBackup(backupSpiritual, spiritualHistory, (s) => s.dateString);
      _nextDayTodos = _mergeBackup(backupTodos, _nextDayTodos, (t) => t.targetDateString);
      _customDailyLogs = _mergeBackup(backupCustomLogs, _customDailyLogs, (l) => l.id);
      mergeSort(_customDailyLogs, compare: (a, b) => b.dateString.compareTo(a.dateString));
      weeklyReports = _mergeBackup(backupReports, weeklyReports, (w) => w.weekStartDate)
        ..sort((a, b) => b.weekStartDate.compareTo(a.weekStartDate));
      _completedScheduleItemsByDate = {..._completedScheduleItemsByDate, ...backupCompletedItems};
      _deletedScheduleItemsByDate = {..._deletedScheduleItemsByDate, ...backupDeletedItems};
      _scheduleCustomOrder = {..._scheduleCustomOrder, ...backupOrder};
      _foodHistory = _mergeBackup(backupFood, _foodHistory, (f) => '${f['date']}|${f['time']}|${f['food']}');
      mergeSort(_foodHistory, compare: (a, b) => '${b['date']}'.compareTo('${a['date']}'));
      _customExtraMetrics = _mergeBackup(backupMetrics, _customExtraMetrics, (m) => '${m['id']}');
      _customWorkoutRoutines = _mergeBackup(backupRoutines, _customWorkoutRoutines, (r) => '${r['id']}');
      _pinnedWorkoutSplits = newPinnedSplits;
      _lastActiveWorkoutSplit = newActiveSplit;
      _workoutHistory = _mergeBackup(backupWorkouts, _workoutHistory, (w) => '${w.dateString}|${w.splitName}');
      mergeSort(_workoutHistory, compare: (a, b) => a.dateString.compareTo(b.dateString));
      _bookTracker = newBookTracker;
      if (_bookTracker.lastReadDate != todayString) _bookTracker.resetForNewDay();
      _completedBooks =
          _mergeBackup(backupCompletedBooks, _completedBooks, (b) => '${b.title}|${b.dateCompleted}');
      _userBooks = _mergeBackup(backupBooks, _userBooks, (b) => '${b['title']}');
      _learningSkills = _mergeBackup(backupSkills, _learningSkills, (s) => s.id);
      _todaySelectedSkillIds = newSelectedSkills;

      _customAlarms = _mergeBackup(backupAlarms, _customAlarms, (a) => a.id);
      _customReminders = _mergeBackup(backupReminders, _customReminders, (r) => r.id);
      for (final alarm in _customAlarms) {
        alarm.soundPath = _soundOnThisDevice(alarm.soundPath);
      }
      for (final reminder in _customReminders) {
        reminder.soundPath = _soundOnThisDevice(reminder.soundPath);
      }
      schedule.wakeAlarmSoundPath = _soundOnThisDevice(schedule.wakeAlarmSoundPath);
      schedule.prayerAlarmSoundPath = _soundOnThisDevice(schedule.prayerAlarmSoundPath);
      schedule.notificationSoundPath = _soundOnThisDevice(schedule.notificationSoundPath);

      _saveAll();
      // Restored alarms only ring once they are scheduled with the device.
      if (_isLoaded) syncAllAlarmsAndReminders(force: true).catchError((_) {});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Drops a custom sound file that is missing here, such as after moving to a
  /// new phone, so the alarm falls back to its default sound.
  String? _soundOnThisDevice(String? path) {
    if (path == null || path.startsWith('assets/') || kIsWeb) return path;
    return File(path).existsSync() ? path : null;
  }

  List<T> _mergeBackup<T>(List<T> backup, List<T> current, String Function(T) keyOf) {
    final backupKeys = backup.map(keyOf).toSet();
    return [...backup, ...current.where((item) => !backupKeys.contains(keyOf(item)))];
  }

  void restartOnboarding() {
    hasSeenOnboarding = false;
    _saveAll();
  }
  // --- Missing methods to fix compiler errors ---
    bool _showDailyAssessment = false;
  bool get showDailyAssessment => _showDailyAssessment;
  set showDailyAssessment(bool value) {
    _showDailyAssessment = value;
    notifyListeners();
  }
  void completeDailyAssessment(Map<String, String> answers) { showDailyAssessment = false; notifyListeners(); }

  bool gymModeEnabled = true;

  void triggerMorningLockout(bool active, {int? durationMinutes}) {}
  String? get morningLockoutEndTimeStr => null;
  void toggleMorningRoutineLogged() {}
  
  String get vaultPin => '2026';

  final Map<String, String> _customPillarTitles = {};

  IconData getPillarIcon(String id) {
    final norm = _normalizePillarId(id);
    switch (norm) {
      case 'focus':
        return Icons.center_focus_strong;
      case 'faith':
        return Icons.auto_stories_outlined;
      case 'body':
        return Icons.fitness_center;
      case 'recovery':
        return Icons.shield_outlined;
      default:
        return Icons.star_border;
    }
  }

  Color getPillarColor(String id) {
    final norm = _normalizePillarId(id);
    switch (norm) {
      case 'focus':
        return const Color(0xFF00E5FF);
      case 'faith':
        return const Color(0xFFFFB300);
      case 'body':
        return const Color(0xFF00E676);
      case 'recovery':
        return const Color(0xFFFF5252);
      default:
        return Colors.white;
    }
  }

  String getPillarTitle(String id) {
    final norm = _normalizePillarId(id);
    if (_customPillarTitles.containsKey(norm) && _customPillarTitles[norm]!.isNotEmpty) {
      return _customPillarTitles[norm]!;
    }
    switch (norm) {
      case 'focus':
        return 'Focus & Mental';
      case 'faith':
        return 'Faith & Spiritual';
      case 'body':
        return 'Body & Physical';
      case 'recovery':
        return 'Recovery & Clean Streaks';
      default:
        return 'Discipline Pillar';
    }
  }

  String getPillarShortTitle(String id) {
    final norm = _normalizePillarId(id);
    switch (norm) {
      case 'focus':
        return 'Focus';
      case 'faith':
        return 'Faith';
      case 'body':
        return 'Body';
      case 'recovery':
        return 'Recovery';
      default:
        return 'Pillar';
    }
  }

  String getPillarDescription(String id) {
    final norm = _normalizePillarId(id);
    switch (norm) {
      case 'focus':
        return 'Deep focus sessions, skill progression & reading tracking';
      case 'faith':
        return 'Daily prayer, scripture reading & gratitude logging';
      case 'body':
        return 'Gym workouts, progressive overload & rep targets';
      case 'recovery':
        return 'Clean habit tracking, urge control & accountability';
      default:
        return 'Core discipline pillar for daily execution';
    }
  }
  
  // Dynamic User Pillars
  bool isPillarEnabled(String id) {
    final norm = _normalizePillarId(id);
    return _enabledPillars.contains(norm);
  }

  String _normalizePillarId(String id) {
    if (id == 'mental') return 'focus';
    if (id == 'spiritual') return 'faith';
    if (id == 'physical') return 'body';
    return id.toLowerCase();
  }

  void setPillarEnabled(String id, bool enabled) {
    final norm = _normalizePillarId(id);
    if (enabled) {
      if (!_enabledPillars.contains(norm)) {
        _enabledPillars.add(norm);
      }
    } else {
      if (_enabledPillars.length > 1) {
        _enabledPillars.remove(norm);
      }
    }
    _prefs?.setStringList('enabledPillars', _enabledPillars);
    _saveAll();
    notifyListeners();
  }

  List<String> get activePillarIds {
    final list = <String>[];
    if (isPillarEnabled('focus')) list.add('mental');
    if (isPillarEnabled('faith')) list.add('spiritual');
    if (isPillarEnabled('body')) list.add('physical');
    if (isPillarEnabled('recovery')) list.add('recovery');
    return list;
  }

  int get totalActivePillarsCount => _enabledPillars.length;

  bool get isFocusPillarCompletedToday =>
      todayLog.mentalCheckIn ||
      todayLog.readingMinutes > 0 ||
      todayLog.readingPages > 0 ||
      todayLog.pomodoroLogs.isNotEmpty;

  bool get isFaithPillarCompletedToday =>
      todayLog.spiritualCheckIn ||
      spiritualHistory.any((s) => s.dateString == todayString && (s.spokenToGod || s.bibleReadingLogged || s.reallyConnected));

  bool get isBodyPillarCompletedToday =>
      todayLog.physicalCheckIn ||
      todayLog.pushupReps > 0 ||
      todayLog.handGripReps > 0 ||
      todayLog.dumbbellReps > 0 ||
      todayLog.squatReps > 0 ||
      todayLog.absReps > 0 ||
      todayLog.waterCount > 0 ||
      todayLog.waterBottles > 0 ||
      todayLog.waterSachets > 0;

  bool get isRecoveryPillarCompletedToday =>
      todayLog.recoveryCheckIn ||
      recoveryHistory.any((r) => r.dateString == todayString && r.isCleanDay);

  int get completedActivePillarsCount {
    int count = 0;
    if (isPillarEnabled('focus') && isFocusPillarCompletedToday) count++;
    if (isPillarEnabled('faith') && isFaithPillarCompletedToday) count++;
    if (isPillarEnabled('body') && isBodyPillarCompletedToday) count++;
    if (isPillarEnabled('recovery') && isRecoveryPillarCompletedToday) count++;
    return count;
  }

  double get todayCompletionRate {
    if (_enabledPillars.isEmpty) return 0.0;
    return (completedActivePillarsCount / _enabledPillars.length).clamp(0.0, 1.0);
  }

  bool get isTodayFullyCompleted =>
      completedActivePillarsCount == totalActivePillarsCount && totalActivePillarsCount > 0;

  void disablePillar(String id) => setPillarEnabled(id, false);
  void updatePillarTitle(String id, String title) {
    final norm = _normalizePillarId(id);
    if (title.trim().isNotEmpty) {
      _customPillarTitles[norm] = title.trim();
      _saveAll();
      notifyListeners();
    }
  }

  // Recovery Security Methods
  void setRecoveryLockedWithPin(bool val) {
    _recoveryLockedWithPin = val;
    _prefs?.setBool('recoveryLockedWithPin', val);
    _saveAll();
    notifyListeners();
  }

  String get recoveryPin => schedule.recoveryPin.isNotEmpty ? schedule.recoveryPin : '2026';

  void setRecoveryPin(String newPin) {
    schedule.recoveryPin = newPin;
    _saveAll();
    notifyListeners();
  }

  bool unlockRecovery(String pin) {
    if (pin.trim() == recoveryPin.trim()) {
      isRecoveryUnlockedSession = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  // Weekly Reports Methods
  void markWeeklyReportsViewed() {
    _hasUnreadWeeklyReport = false;
    _prefs?.setBool('hasUnreadWeeklyReport', false);
    notifyListeners();
  }

  void addWeeklyReport(WeeklyReport report) {
    weeklyReports.removeWhere((r) => r.weekStartDate == report.weekStartDate);
    weeklyReports.insert(0, report);
    _hasUnreadWeeklyReport = true;
    _saveAll();
    notifyListeners();
  }

  void updateProfileBioData({
    String? name,
    String? headline,
    String? fullBio,
    String? contactEmail,
    String? shortBio,
    String? gender,
    String? dob,
  }) {
    if (name != null && name.trim().isNotEmpty) profile.name = name.trim();
    if (headline != null) profile.headline = headline.trim();
    if (fullBio != null) profile.fullBio = fullBio.trim();
    if (contactEmail != null) profile.contactEmail = contactEmail.trim();
    if (shortBio != null) profile.shortBio = shortBio.trim();
    if (gender != null) profile.gender = gender.trim();
    if (dob != null) profile.dob = dob.trim();
    _saveAll();
    notifyListeners();
  }

  void saveProfile(UserProfile updatedProfile) {
    profile = updatedProfile;
    _saveAll();
    notifyListeners();
  }
  
  DateTime? _getNextOccurrence(String timeStr, {String frequency = 'Daily', List<String>? customDays, DateTime? fromTime}) {
    try {
      final clean = timeStr.trim();
      final now = fromTime ?? DateTime.now();

      // Handle interval-based time strings like "30m Interval", "60m", etc.
      if (!clean.contains(':') && (clean.toLowerCase().contains('m') || clean.toLowerCase().contains('interval'))) {
        final match = RegExp(r'\d+').firstMatch(clean);
        final mins = match != null ? int.tryParse(match.group(0)!) ?? 30 : 30;
        return now.add(Duration(minutes: mins));
      }

      final parts = clean.split(' ');
      final hm = parts[0].split(':');
      int h = int.parse(hm[0]);
      final m = int.parse(hm[1]);
      if (parts.length > 1 && parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
      if (parts.length > 1 && parts[1].toUpperCase() == 'AM' && h == 12) h = 0;

      var scheduled = DateTime(now.year, now.month, now.day, h, m);
      if (scheduled.isBefore(now) || scheduled.isAtSameMomentAs(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      if (frequency == 'Weekdays') {
        while (scheduled.weekday == DateTime.saturday || scheduled.weekday == DateTime.sunday) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
      } else if (frequency == 'Weekends') {
        while (scheduled.weekday != DateTime.saturday && scheduled.weekday != DateTime.sunday) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
      } else if (frequency == 'Weekly') {
        if (customDays != null && customDays.isNotEmpty) {
          const dayMap = {'Mon': 1, 'Tue': 2, 'Wed': 3, 'Thu': 4, 'Fri': 5, 'Sat': 6, 'Sun': 7};
          final targetDays = customDays.map((d) => dayMap[d]).whereType<int>().toSet();
          if (targetDays.isNotEmpty) {
            int count = 0;
            while (!targetDays.contains(scheduled.weekday) && count < 14) {
              scheduled = scheduled.add(const Duration(days: 1));
              count++;
            }
          }
        }
      } else if (frequency == 'Custom Days' && customDays != null && customDays.isNotEmpty) {
        const dayMap = {'Mon': 1, 'Tue': 2, 'Wed': 3, 'Thu': 4, 'Fri': 5, 'Sat': 6, 'Sun': 7};
        final targetDays = customDays.map((d) => dayMap[d]).whereType<int>().toSet();
        if (targetDays.isNotEmpty) {
          int count = 0;
          while (!targetDays.contains(scheduled.weekday) && count < 14) {
            scheduled = scheduled.add(const Duration(days: 1));
            count++;
          }
        }
      }
      return scheduled;
    } catch (e) {
      debugPrint('Error parsing time string $timeStr: $e');
      return null;
    }
  }

  Future<void> syncAlarmWithDevice(CustomAlarmItem alarm) async {
    final int alarmId = (alarm.id.hashCode.abs() % 90000) + 10000;
    try {
      await Alarm.stop(alarmId);
    } catch (_) {}

    if (!alarm.isEnabled) return;

    final nextTime = _getNextOccurrence(
      alarm.timeString,
      frequency: alarm.frequency,
      customDays: alarm.customDays,
    );
    if (nextTime == null) return;

    try {
      final audioPath = (alarm.soundPath != null && alarm.soundPath!.isNotEmpty)
          ? alarm.soundPath!
          : 'assets/sounds/flee_alarm.wav';

      await Alarm.set(
        alarmSettings: AlarmSettings(
          id: alarmId,
          dateTime: nextTime,
          assetAudioPath: audioPath,
          volumeSettings: VolumeSettings.fade(
            volume: schedule.customAlarmVolume,
            fadeDuration: const Duration(seconds: 2),
            volumeEnforced: true,
          ),
          notificationSettings: NotificationSettings(
            title: '🔔 ${alarm.title}',
            body: 'Scheduled alarm for ${alarm.timeString}',
            stopButton: 'STOP',
          ),
          loopAudio: true,
          vibrate: true,
          warningNotificationOnKill: false,
        ),
      );
    } catch (e) {
      debugPrint('Error scheduling alarm $alarmId: $e');
    }
  }

  Future<void> updateScheduleAnchors() async {
    // 1. Wake anchor (ID 101)
    try { await Alarm.stop(101); } catch (_) {}
    if (schedule.wakeAlarmEnabled && schedule.wakeTime.isNotEmpty) {
      final dt = _getNextOccurrence(schedule.wakeTime);
      if (dt != null) {
        try {
          await Alarm.set(
            alarmSettings: AlarmSettings(
              id: 101,
              dateTime: dt,
              assetAudioPath: (schedule.wakeAlarmSoundPath?.isNotEmpty == true) ? schedule.wakeAlarmSoundPath! : 'assets/sounds/flee_alarm.wav',
              volumeSettings: VolumeSettings.fixed(
                volume: 1.0,
                volumeEnforced: true,
              ),
              notificationSettings: const NotificationSettings(
                title: '🌅 Wake & Consecration',
                body: 'Your day begins now. Win the morning. Tap STOP to disarm.',
                stopButton: 'STOP',
              ),
              loopAudio: true,
              vibrate: true,
              warningNotificationOnKill: false,
              androidFullScreenIntent: true,
            ),
          );
        } catch (e) {
          debugPrint('Error setting wake alarm: $e');
        }
      }
    }

    // 2. Family Check-in (ID 103)
    try { await Alarm.stop(103); } catch (_) {}
    if (schedule.familyAlarmEnabled && schedule.familyCheckInTime.isNotEmpty) {
      final dt = _getNextOccurrence(schedule.familyCheckInTime);
      if (dt != null) {
        try {
          await Alarm.set(
            alarmSettings: AlarmSettings(
              id: 103,
              dateTime: dt,
              assetAudioPath: 'assets/sounds/flee_alarm.wav',
              volumeSettings: VolumeSettings.fade(
                volume: schedule.customAlarmVolume,
                fadeDuration: const Duration(seconds: 2),
                volumeEnforced: true,
              ),
              notificationSettings: const NotificationSettings(
                title: '📞 Family & Friends Check-In',
                body: 'Take a moment to check in with family.',
                stopButton: 'STOP',
              ),
              loopAudio: true,
              vibrate: true,
              warningNotificationOnKill: false,
            ),
          );
        } catch (e) {
          debugPrint('Error setting family alarm: $e');
        }
      }
    }

    // 3. Babe Check-in (ID 104)
    try { await Alarm.stop(104); } catch (_) {}
    if (schedule.babeAlarmEnabled && schedule.babeCheckInTime.isNotEmpty) {
      final dt = _getNextOccurrence(schedule.babeCheckInTime);
      if (dt != null) {
        try {
          await Alarm.set(
            alarmSettings: AlarmSettings(
              id: 104,
              dateTime: dt,
              assetAudioPath: 'assets/sounds/flee_alarm.wav',
              volumeSettings: VolumeSettings.fade(
                volume: schedule.customAlarmVolume,
                fadeDuration: const Duration(seconds: 2),
                volumeEnforced: true,
              ),
              notificationSettings: const NotificationSettings(
                title: '❤️ Babe Check-In',
                body: 'Special check-in moment.',
                stopButton: 'STOP',
              ),
              loopAudio: true,
              vibrate: true,
              warningNotificationOnKill: false,
            ),
          );
        } catch (e) {
          debugPrint('Error setting babe alarm: $e');
        }
      }
    }

    // 4. Night Prayer (ID 102)
    try { await Alarm.stop(102); } catch (_) {}
    if (schedule.prayerAlarmEnabled && schedule.prayerTime.isNotEmpty) {
      final dt = _getNextOccurrence(schedule.prayerTime);
      if (dt != null) {
        try {
          await Alarm.set(
            alarmSettings: AlarmSettings(
              id: 102,
              dateTime: dt,
              assetAudioPath: (schedule.prayerAlarmSoundPath?.isNotEmpty == true) ? schedule.prayerAlarmSoundPath! : 'assets/sounds/flee_alarm.wav',
              volumeSettings: VolumeSettings.fade(
                volume: schedule.prayerAlarmVolume,
                fadeDuration: const Duration(seconds: 2),
                volumeEnforced: true,
              ),
              notificationSettings: const NotificationSettings(
                title: '🙏 Night Prayer & Consecration',
                body: 'Consecrate the evening before sleep.',
                stopButton: 'STOP',
              ),
              loopAudio: true,
              vibrate: true,
              warningNotificationOnKill: false,
            ),
          );
        } catch (e) {
          debugPrint('Error setting prayer alarm: $e');
        }
      }
    }

    // Reschedule all custom alarms
    for (final ca in _customAlarms) {
      await syncAlarmWithDevice(ca);
    }
  }

  void resetTodayPhysical() {
    todayLog.pushupReps = 0;
    todayLog.handGripReps = 0;
    todayLog.dumbbellReps = 0;
    todayLog.dumbbellSets = 0;
    todayLog.squatReps = 0;
    todayLog.absReps = 0;
    todayLog.waterBottles = 0;
    todayLog.waterSachets = 0;
    todayLog.waterCount = 0;
    for (final k in todayLog.customBodyMetrics.keys) {
      todayLog.customBodyMetrics[k] = 0;
    }
    for (final m in _customExtraMetrics) {
      m['currentReps'] = 0;
    }
    todayLog.physicalCheckIn = false;
    _saveAll();
    notifyListeners();
  }

  void logEveningPrayer() {
    todayLog.spiritualCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void logBibleReading({required String book, String? chapters, String? reflection}) {
    todayLog.spiritualCheckIn = true;
    spiritualHistory.insert(0, SpiritualCheckInEntry(
      dateString: todayString,
      bibleReadingLogged: true,
      bibleBook: book,
      bibleChapters: chapters,
      bibleReflection: reflection,
      loggedTimeStr: DateFormat('h:mm a').format(DateTime.now()),
    ));
    _saveAll();
    notifyListeners();
  }

  void answerPrayerRequest(String id, [String? ans]) {
    final idx = prayerRequests.indexWhere((p) => p.id == id);
    if (idx != -1) {
      try {
        prayerRequests[idx].isAnswered = true;
        prayerRequests[idx].dateAnswered = DateTime.now();
      } catch (_) {}
      _saveAll();
      notifyListeners();
    }
  }

  void setSectionCollapsed(String section, bool collapsed) {
    _prefs?.setBool('collapsed_$section', collapsed);
    notifyListeners();
  }

  bool isSectionCollapsed(String section, {bool defaultVal = false}) {
    return _prefs?.getBool('collapsed_$section') ?? defaultVal;
  }

  void deleteCustomBodyMetric(String metric) {
    todayLog.customBodyMetrics.remove(metric);
    _customExtraMetrics.removeWhere((m) => m['title'] == metric);
    _saveAll();
    notifyListeners();
  }

  void renameCustomBodyMetric(String oldName, String newName) {
    if (todayLog.customBodyMetrics.containsKey(oldName)) {
      final val = todayLog.customBodyMetrics.remove(oldName) ?? 0;
      todayLog.customBodyMetrics[newName] = val;
    }
    final extraIdx = _customExtraMetrics.indexWhere((m) => m['title'] == oldName);
    if (extraIdx != -1) {
      _customExtraMetrics[extraIdx]['title'] = newName;
    }
    _saveAll();
    notifyListeners();
  }

  List<Map<String, dynamic>> _foodHistory = [];
  List<dynamic> get foodHistory => _foodHistory;

  void logFood(String food) {
    if (food.trim().isEmpty) return;
    final entry = {
      'food': food.trim(),
      'desc': food.trim(),
      'time': DateFormat('h:mm a').format(DateTime.now()),
      'date': todayString,
    };
    _foodHistory.insert(0, entry);
    todayLog.meals.insert(0, entry);
    todayLog.physicalCheckIn = true;
    if (_foodHistory.length > 100) {
      _foodHistory = _foodHistory.sublist(0, 100);
    }
    _prefs?.setString('foodHistory', jsonEncode(_foodHistory));
    _saveAll();
    notifyListeners();
  }

  void deleteFoodEntry(dynamic entry) {
    if (entry is! Map) return;
    _foodHistory.removeWhere((e) =>
        e == entry ||
        (e['date'] == entry['date'] &&
            e['time'] == entry['time'] &&
            (e['food'] == entry['food'] || e['desc'] == entry['desc'])));
    todayLog.meals.removeWhere((e) =>
        e == entry ||
        (e['time'] == entry['time'] &&
            (e['food'] == entry['food'] || e['desc'] == entry['desc'])));
    _prefs?.setString('foodHistory', jsonEncode(_foodHistory));
    _saveAll();
    notifyListeners();
  }

  int get pushupStreak {
    int streak = (todayLog.pushupReps > 0) ? 1 : 0;
    for (final log in dailyHistory.reversed) {
      if (log.pushupReps > 0) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  int get handGripStreak {
    int streak = (todayLog.handGripReps > 0) ? 1 : 0;
    for (final log in dailyHistory.reversed) {
      if (log.handGripReps > 0) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  void incrementDumbbellReps(int delta) {
    todayLog.dumbbellReps = (todayLog.dumbbellReps + delta).clamp(0, 5000);
    todayLog.physicalCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void incrementSquatReps(int delta) {
    todayLog.squatReps = (todayLog.squatReps + delta).clamp(0, 5000);
    todayLog.physicalCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void incrementAbsReps(int delta) {
    todayLog.absReps = (todayLog.absReps + delta).clamp(0, 5000);
    todayLog.physicalCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void setPushupReps(int val) {
    todayLog.pushupReps = val.clamp(0, 5000);
    try {
      final pushupItem = morningRoutine.firstWhere((i) => i.id == 'pushups');
      pushupItem.currentReps = todayLog.pushupReps;
      if (pushupItem.currentReps >= pushupItem.targetReps) {
        pushupItem.isCompleted = true;
      }
    } catch (_) {}
    todayLog.physicalCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void setHandGripReps(int val) {
    todayLog.handGripReps = val.clamp(0, 5000);
    try {
      final gripItem = morningRoutine.firstWhere((i) => i.id == 'hand_grips');
      gripItem.currentReps = todayLog.handGripReps;
      if (gripItem.currentReps >= gripItem.targetReps) {
        gripItem.isCompleted = true;
      }
    } catch (_) {}
    todayLog.physicalCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void setPushupRepsForDate(String dateStr, int val) {
    final log = getDailyLogForDate(dateStr);
    log.pushupReps = val.clamp(0, 5000);
    if (val > 0) log.physicalCheckIn = true;
    if (dateStr == todayString) {
      try {
        final pushupItem = morningRoutine.firstWhere((i) => i.id == 'pushups');
        pushupItem.currentReps = log.pushupReps;
        if (pushupItem.currentReps >= pushupItem.targetReps) {
          pushupItem.isCompleted = true;
        }
      } catch (_) {}
    }
    _saveAll();
    notifyListeners();
  }

  void setHandGripRepsForDate(String dateStr, int val) {
    final log = getDailyLogForDate(dateStr);
    log.handGripReps = val.clamp(0, 5000);
    if (val > 0) log.physicalCheckIn = true;
    if (dateStr == todayString) {
      try {
        final gripItem = morningRoutine.firstWhere((i) => i.id == 'hand_grips');
        gripItem.currentReps = log.handGripReps;
        if (gripItem.currentReps >= gripItem.targetReps) {
          gripItem.isCompleted = true;
        }
      } catch (_) {}
    }
    _saveAll();
    notifyListeners();
  }

  void setDailyRepsForDate(String dateStr, {int? dumbbells, int? dumbbellSets, int? squats, int? abs}) {
    final log = getDailyLogForDate(dateStr);
    if (dumbbells != null) log.dumbbellReps = dumbbells.clamp(0, 10000);
    if (dumbbellSets != null) log.dumbbellSets = dumbbellSets.clamp(0, 500);
    if (squats != null) log.squatReps = squats.clamp(0, 10000);
    if (abs != null) log.absReps = abs.clamp(0, 10000);
    if (log.dumbbellReps > 0 || log.squatReps > 0 || log.absReps > 0) {
      log.physicalCheckIn = true;
    }
    _saveAll();
    notifyListeners();
  }

  void updateWaterLogForDate(String dateStr, {int? bottles, int? sachets, int? glasses, int? ml}) {
    final log = getDailyLogForDate(dateStr);
    if (bottles != null) {
      log.waterBottles = bottles.clamp(0, 50);
      log.waterCount = log.waterBottles;
    }
    if (sachets != null) {
      log.waterSachets = sachets.clamp(0, 50);
    }
    if (glasses != null) {
      log.customBodyMetrics['water_glasses'] = glasses.clamp(0, 50);
    }
    if (ml != null) {
      log.customBodyMetrics['water_ml'] = ml.clamp(0, 10000);
    }
    final num g = log.customBodyMetrics['water_glasses'] as num? ?? 0;
    final num m = log.customBodyMetrics['water_ml'] as num? ?? 0;
    log.waterCount = log.waterBottles + (log.waterSachets * 0.5).round() + (g * 0.25).round();
    if (log.waterBottles > 0 || log.waterSachets > 0 || g > 0 || m > 0) {
      log.physicalCheckIn = true;
    }
    _saveAll();
    notifyListeners();
  }

  void updateWorkoutSession(WorkoutSession session) {
    final idx = _workoutHistory.indexWhere((s) => s.id == session.id || (s.dateString == session.dateString && s.splitName == session.splitName));
    if (idx != -1) {
      _workoutHistory[idx] = session;
    } else {
      _workoutHistory.add(session);
    }
    if (session.dateString == todayString) {
      final totalReps = session.exercises.fold<int>(
        0, (sum, e) => sum + e.sets.fold<int>(0, (s2, set) => s2 + set.reps),
      );
      final totalSets = session.exercises.fold<int>(0, (sum, e) => sum + e.sets.length);
      todayLog.dumbbellReps = totalReps;
      todayLog.dumbbellSets = totalSets;
      if (session.isCompleted) {
        todayLog.physicalCheckIn = true;
      }
    }
    _saveAll();
    notifyListeners();
  }

  void deleteWorkoutSession(WorkoutSession session) {
    _workoutHistory.removeWhere((s) => s.id == session.id || (s.dateString == session.dateString && s.splitName == session.splitName));
    if (session.dateString == todayString) {
      final remainingToday = _workoutHistory.where((s) => s.dateString == todayString).toList();
      if (remainingToday.isEmpty) {
        todayLog.dumbbellReps = 0;
        todayLog.dumbbellSets = 0;
      } else {
        todayLog.dumbbellReps = remainingToday.fold<int>(
          0, (sum, s) => sum + s.exercises.fold<int>(0, (sum2, e) => sum2 + e.sets.fold<int>(0, (s2, set) => s2 + set.reps)),
        );
        todayLog.dumbbellSets = remainingToday.fold<int>(
          0, (sum, s) => sum + s.exercises.fold<int>(0, (sum2, e) => sum2 + e.sets.length),
        );
      }
    }
    _saveAll();
    notifyListeners();
  }

  ValueNotifier<dynamic> newlyUnlockedBadgeNotifier = ValueNotifier<dynamic>(null);
  void acknowledgeBadge([String? id]) {}

  Future<void> triggerInstantProgressNotification() async {
    if (_notificationsPlugin == null) return;
    try {
      final done = completedActivePillarsCount;
      final total = totalActivePillarsCount;
      final pct = total > 0 ? ((done / total) * 100).toInt() : 0;
      await _notificationsPlugin!.show(
        99990,
        '⚔️ XLOCK · Active in Background',
        '$done/$total Pillars Done ($pct%) · Streak: $currentStreak Days · Tap to resume',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'live_progress_v1',
            'Live Progress Summary',
            channelDescription: 'Daily completion progress and background service',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            autoCancel: false,
            showWhen: true,
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> clearInstantProgressNotification() async {
    if (_notificationsPlugin == null) return;
    try {
      await _notificationsPlugin!.cancel(99990);
    } catch (_) {}
  }
  void checkDayOnResume() {
    checkDayTransition();
    notifyListeners();
  }
  void deactivateWorkOvertime() {}
  bool get isMorningLockoutActive => false;

  void setTodayMood(dynamic mood) {
    todayLog.mood = mood?.toString();
    _lastEvaluationDate = todayString;
    _prefs?.setString('lastEvaluationDate', todayString);
    todayLog.dailyEvaluationCompleted = true;
    _saveAll();
    notifyListeners();
  }

  void addPrayerRequest(dynamic req) {
    if (req != null) {
      prayerRequests.add(req);
      _saveAll();
      notifyListeners();
    }
  }

  void deletePrayerRequest(dynamic id) {
    prayerRequests.removeWhere((p) => p.id == id.toString());
    _saveAll();
    notifyListeners();
  }

  void resetTodaySpiritual() {
    todayLog.spiritualCheckIn = false;
    todayLog.isFastingToday = false;
    _saveAll();
    notifyListeners();
  }

  List<String> _todaySelectedSkillIds = [];
  List<dynamic> get todaySelectedSkillIds => _todaySelectedSkillIds;
  void setTodaySelectedSkills(dynamic skills) {
    if (skills is List<String>) {
      _todaySelectedSkillIds = skills;
    } else if (skills is List) {
      _todaySelectedSkillIds = skills.map((e) => e.toString()).toList();
    }
    _saveAll();
    notifyListeners();
  }

  // Schedule Custom Ordering (Drag & Drop Reordering)
  Map<String, List<String>> _scheduleCustomOrder = {};
  List<String> getScheduleOrderForDate(String dateStr) => _scheduleCustomOrder[dateStr] ?? [];
  void setScheduleOrderForDate(String dateStr, List<String> orderedIds) {
    _scheduleCustomOrder[dateStr] = orderedIds;
    _saveAll();
    notifyListeners();
  }

  // Gym Rest Timer State & Actions (Works in background & outside app)
  DateTime? _gymRestEndTime;
  int _gymRestInitialSeconds = 0;

  DateTime? get gymRestEndTime => _gymRestEndTime;
  int get gymRestInitialSeconds => _gymRestInitialSeconds;
  bool get isGymRestRunning => _gymRestEndTime != null && DateTime.now().isBefore(_gymRestEndTime!);
  int get gymRestRemainingSeconds {
    if (_gymRestEndTime == null) return 0;
    final diff = _gymRestEndTime!.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  Future<void> startGymRestTimer(int seconds) async {
    _gymRestInitialSeconds = seconds;
    _gymRestEndTime = DateTime.now().add(Duration(seconds: seconds));
    
    try {
      await Alarm.stop(99999);
    } catch (_) {}

    final alarmSettings = AlarmSettings(
      id: 99999,
      dateTime: _gymRestEndTime!,
      assetAudioPath: 'assets/sounds/timer_beep.wav',
      loopAudio: true,
      vibrate: true,
      volumeSettings: VolumeSettings.fixed(
        volume: schedule.customAlarmVolume.clamp(0.2, 1.0),
        volumeEnforced: true,
      ),
      notificationSettings: const NotificationSettings(
        title: 'REST OVER! 🔥',
        body: 'Time to attack your next set with maximum intensity!',
        stopButton: 'STOP',
      ),
      warningNotificationOnKill: false,
    );
    await Alarm.set(alarmSettings: alarmSettings);
    notifyListeners();
  }

  Future<void> cancelGymRestTimer() async {
    _gymRestEndTime = null;
    _gymRestInitialSeconds = 0;
    try {
      await Alarm.stop(99999);
    } catch (_) {}
    notifyListeners();
  }

  void clearGymRestTimer() {
    _gymRestEndTime = null;
    _gymRestInitialSeconds = 0;
    notifyListeners();
  }

  // Workout Routines & Workout History
  List<WorkoutSession> get workoutHistory => _workoutHistory;
  List<Map<String, dynamic>> get customWorkoutRoutines => _customWorkoutRoutines;
  List<String> get pinnedWorkoutSplits => _pinnedWorkoutSplits;

  bool isWorkoutSplitPinned(String splitName) {
    return _pinnedWorkoutSplits.contains(splitName.trim());
  }

  void togglePinWorkoutSplit(String splitName) {
    final clean = splitName.trim();
    if (_pinnedWorkoutSplits.contains(clean)) {
      _pinnedWorkoutSplits.remove(clean);
    } else {
      _pinnedWorkoutSplits.add(clean);
    }
    _saveAll();
    notifyListeners();
  }

  int getWorkoutStreak() {
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final d = now.subtract(Duration(days: i));
      final dStr = DateFormat('yyyy-MM-dd').format(d);
      final bool hasGym = _workoutHistory.any((s) => s.dateString == dStr && s.isCompleted);
      final DailyLog dLog = getDailyLogForDate(dStr);
      final bool hasReps = dLog.physicalCheckIn ||
          dLog.pushupReps > 0 ||
          dLog.handGripReps > 0 ||
          dLog.dumbbellReps > 0 ||
          dLog.squatReps > 0 ||
          dLog.absReps > 0;

      if (hasGym || hasReps) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }
    return streak;
  }

  int getSpiritualStreak() {
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final d = now.subtract(Duration(days: i));
      final dStr = DateFormat('yyyy-MM-dd').format(d);
      final bool hasSpiritualLog = spiritualHistory.any((s) => s.dateString == dStr);
      final DailyLog dLog = getDailyLogForDate(dStr);
      final bool hasFaith = dLog.spiritualCheckIn || hasSpiritualLog;

      if (hasFaith) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }
    return streak > spiritualStreak ? streak : spiritualStreak;
  }

  void addCustomWorkoutRoutine(String name, List<String> exercises) {
    final id = 'routine_${DateTime.now().millisecondsSinceEpoch}';
    _customWorkoutRoutines.add({
      'id': id,
      'name': name.trim(),
      'exerciseNames': exercises,
      'createdAt': DateTime.now().toIso8601String(),
    });
    _saveAll();
    notifyListeners();
  }

  void updateCustomWorkoutRoutine(String id, String name, List<String> exercises) {
    final idx = _customWorkoutRoutines.indexWhere((r) => r['id'] == id);
    if (idx != -1) {
      _customWorkoutRoutines[idx]['name'] = name.trim();
      _customWorkoutRoutines[idx]['exerciseNames'] = exercises;
      _saveAll();
      notifyListeners();
    }
  }

  void deleteCustomWorkoutRoutine(String id) {
    _customWorkoutRoutines.removeWhere((r) => r['id'] == id);
    _saveAll();
    notifyListeners();
  }

  Color get activeMoodColor {
    try {
      if (dailyHistory.isNotEmpty) {
        final m = todayLog.mood;
        if (m != null && m.isNotEmpty) {
          return MoodOption.fromLabel(m).accentColor;
        }
      }
    } catch (_) {}
    return const Color(0xFFFF9500); // Vibrant orange/ember, never black
  }


  Future<void> updateCustomReminder(String id, {
    String? title,
    String? timeString,
    int? intervalMinutes,
    String? frequency,
    List<String>? customDays,
    String? soundPath,
    int? durationMinutes,
    String? color,
    String? description,
  }) async {
    final cleanId = id.trim();

    // 1. Update or Add in _customReminders
    final remIdx = _customReminders.indexWhere((r) => r.id == cleanId || r.id.toString() == cleanId);
    if (remIdx != -1) {
      final existing = _customReminders[remIdx];
      if (title != null) existing.title = title;
      if (timeString != null) existing.timeString = timeString;
      if (intervalMinutes != null) existing.intervalMinutes = intervalMinutes;
      if (frequency != null) existing.frequency = frequency;
      if (customDays != null) existing.customDays = customDays;
      if (soundPath != null) existing.soundPath = soundPath;
      if (color != null) existing.color = color;
      if (description != null) existing.description = description;
      await syncReminderWithDevice(existing);
    } else {
      final newRem = CustomReminderItem(
        id: cleanId,
        title: title ?? 'Reminder',
        timeString: timeString ?? '12:00 PM',
        intervalMinutes: intervalMinutes ?? 0,
        frequency: frequency ?? 'Daily',
        customDays: customDays,
        soundPath: soundPath ?? 'assets/sounds/reminder_ping.wav',
        color: color ?? 'showerBlue',
        description: description,
      );
      _customReminders.add(newRem);
      await syncReminderWithDevice(newRem);
    }

    // 2. Update in schedule.customScheduleItems
    final itemIdx = schedule.customScheduleItems.indexWhere(
      (item) => item['id'] == cleanId || item['id']?.toString() == cleanId || item['time'] == cleanId,
    );
    if (itemIdx != -1) {
      final old = schedule.customScheduleItems[itemIdx];
      schedule.customScheduleItems[itemIdx] = {
        'id': cleanId,
        'title': title ?? old['title'] ?? 'Reminder',
        'time': timeString ?? old['time'] ?? '12:00 PM',
        'timeString': timeString ?? old['timeString'] ?? old['time'] ?? '12:00 PM',
        'frequency': frequency ?? old['frequency'] ?? 'Daily',
        'customDays': customDays?.join(',') ?? old['customDays'] ?? '',
        'soundPath': soundPath ?? old['soundPath'] ?? '',
        'color': color ?? old['color'] ?? 'showerBlue',
        'duration': durationMinutes?.toString() ?? old['duration'] ?? '',
        'interval': intervalMinutes?.toString() ?? old['interval'] ?? '',
        'description': description ?? old['description'] ?? '',
      };
    } else {
      schedule.customScheduleItems.add({
        'id': cleanId,
        'title': title ?? 'Reminder',
        'time': timeString ?? '12:00 PM',
        'timeString': timeString ?? '12:00 PM',
        'frequency': frequency ?? 'Daily',
        'customDays': customDays?.join(',') ?? '',
        'soundPath': soundPath ?? '',
        'color': color ?? 'showerBlue',
        'duration': durationMinutes?.toString() ?? '',
        'interval': intervalMinutes?.toString() ?? '',
        'description': description ?? '',
      });
    }

    // 3. Clear from per-date deletion cache so edited item is visible
    _deletedScheduleItemsByDate.forEach((k, v) => v.remove(cleanId));

    await _saveAll();
    notifyListeners();
  }

  Future<void> deleteCustomReminder(String id) async {
    await deleteScheduleItemCompletely(id, 'Reminder');
  }

  NextDayToDoList? getTodoListForDate(String dateStr) {
    NextDayToDoList? targetList;
    for (final item in _nextDayTodos) {
      if (item is NextDayToDoList && item.targetDateString == dateStr) {
        targetList = item;
        break;
      }
    }
    if (targetList == null) {
      targetList = NextDayToDoList(
        targetDateString: dateStr,
        createdTimestamp: DateTime.now().toIso8601String(),
        items: [],
      );
      _nextDayTodos.add(targetList);
    }

    // Persist uncompleted tasks: carry over uncompleted items from past lists
    bool carriedOver = false;
    for (final item in _nextDayTodos) {
      if (item is NextDayToDoList && item.targetDateString.compareTo(dateStr) < 0) {
        for (final todo in item.items) {
          if (!todo.isCompleted) {
            final alreadyPresent = targetList.items.any((t) => t.id == todo.id || t.text.trim() == todo.text.trim());
            if (!alreadyPresent) {
              targetList.items.add(NextDayToDoItem(
                id: todo.id,
                text: todo.text,
                isCompleted: false,
              ));
              carriedOver = true;
            }
          }
        }
      }
    }
    if (carriedOver) {
      _saveAll();
    }
    return targetList;
  }

  NextDayToDoList? get todayToDoList => getTodoListForDate(todayString);

  Map<String, List<String>> _deletedScheduleItemsByDate = {};
  Map<String, List<String>> get deletedScheduleItemsByDate => _deletedScheduleItemsByDate;

  bool isScheduleItemDeletedForDate(String dateStr, String itemId) {
    final list = _deletedScheduleItemsByDate[dateStr];
    return list != null && list.contains(itemId);
  }

  void deleteScheduleItemForDate(String dateStr, String itemId) {
    final list = List<String>.from(_deletedScheduleItemsByDate[dateStr] ?? []);
    if (!list.contains(itemId)) {
      list.add(itemId);
      _deletedScheduleItemsByDate[dateStr] = list;
      _saveAll();
      notifyListeners();
    }
  }

  void restoreScheduleItemForDate(String dateStr, String itemId) {
    final list = List<String>.from(_deletedScheduleItemsByDate[dateStr] ?? []);
    if (list.contains(itemId)) {
      list.remove(itemId);
      _deletedScheduleItemsByDate[dateStr] = list;
      _saveAll();
      notifyListeners();
    }
  }

  Future<void> deleteScheduleItemCompletely(String itemId, [String? type]) async {
    final cleanItemId = itemId.trim();

    // 1. Cancel notifications & stop alarms
    final int alarmId = (cleanItemId.hashCode.abs() % 90000) + 10000;
    final int notifId = (cleanItemId.hashCode.abs() % 80000) + 20000;
    try {
      await Alarm.stop(alarmId);
    } catch (_) {}
    for (int i = 0; i <= 40; i++) {
      try {
        await Alarm.stop(notifId + i);
      } catch (_) {}
    }
    if (_notificationsPlugin != null) {
      try {
        await _notificationsPlugin!.cancel(notifId);
        for (int i = 1; i <= 40; i++) {
          await _notificationsPlugin!.cancel(notifId + i);
          await _notificationsPlugin!.cancel(notifId + 100000 + i);
        }
      } catch (_) {}
    }

    // 2. Remove unconditionally from _customReminders
    _customReminders.removeWhere((r) => r.id == cleanItemId || r.id.toString() == cleanItemId);

    // 3. Remove unconditionally from schedule.customScheduleItems
    schedule.customScheduleItems.removeWhere((item) =>
        item['id'] == cleanItemId ||
        item['id']?.toString() == cleanItemId ||
        item['time'] == cleanItemId);

    // 4. Remove unconditionally from _customAlarms
    _customAlarms.removeWhere((a) => a.id == cleanItemId || a.id.toString() == cleanItemId);

    // 5. Remove from To-Dos
    final cleanTodoId = cleanItemId.replaceFirst(RegExp(r'^todo_\d{4}-\d{2}-\d{2}_'), '').replaceFirst('todo_', '');
    for (final list in _nextDayTodos) {
      if (list is NextDayToDoList) {
        list.items.removeWhere((i) => i.id == cleanTodoId || i.id == cleanItemId);
      }
    }

    // 6. Remove from Morning Routine
    morningRoutine.removeWhere((r) => r.id == cleanItemId || r.id.toString() == cleanItemId);

    // 7. If Anchor
    if (cleanItemId == 'anchor_wake') schedule.wakeAlarmEnabled = false;
    if (cleanItemId == 'anchor_prayer') schedule.prayerAlarmEnabled = false;
    if (cleanItemId == 'anchor_family') schedule.familyAlarmEnabled = false;
    if (cleanItemId == 'anchor_babe') schedule.babeAlarmEnabled = false;

    // 8. Clean from per-date caches
    _deletedScheduleItemsByDate.forEach((k, v) => v.remove(cleanItemId));
    _completedScheduleItemsByDate.forEach((k, v) => v.remove(cleanItemId));

    await _saveAll();
    notifyListeners();
  }

  Future<void> scheduleHydrationReminders() async {
    if (_notificationsPlugin == null) return;
    if (!schedule.waterRemindersEnabled) {
      for (int i = 0; i < 8; i++) {
        try {
          await _notificationsPlugin!.cancel(7001 + i);
        } catch (_) {}
      }
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'xlock_water_v2',
      'Hydration Reminders',
      channelDescription: 'Every 2 hours hydration reminders during waking hours',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('water_reminder'),
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);

    // 8 hydration reminders every 2 hours: 8:00 AM to 10:00 PM
    final hydrationHours = [8, 10, 12, 14, 16, 18, 20, 22];
    final now = DateTime.now();

    for (int i = 0; i < hydrationHours.length; i++) {
      final hour = hydrationHours[i];
      final notifId = 7001 + i;
      var scheduledDate = DateTime(now.year, now.month, now.day, hour, 0);
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      try {
        await _notificationsPlugin!.cancel(notifId);
      } catch (_) {}

      try {
        await _notificationsPlugin!.zonedSchedule(
          notifId,
          '💧 Hydration Reminder',
          'Time to drink a glass of water. Stay locked in and energized!',
          tz.TZDateTime.from(scheduledDate, tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {
        try {
          await _notificationsPlugin!.zonedSchedule(
            notifId,
            '💧 Hydration Reminder',
            'Time to drink a glass of water. Stay locked in and energized!',
            tz.TZDateTime.from(scheduledDate, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (e2) {
          debugPrint('Error scheduling hydration reminder at $hour:00: $e2');
        }
      }
    }
  }

  Future<void> scheduleHourlyPulses() async {
    if (_notificationsPlugin == null) return;
    if (!schedule.hourlyPulsesEnabled) {
      for (int h = 7; h <= 23; h++) {
        try {
          await _notificationsPlugin!.cancel(8100 + h);
        } catch (_) {}
      }
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'xlock_pulses_v2',
      'Hourly Pulses',
      channelDescription: 'Hourly time awareness and vibration pulses',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final now = DateTime.now();
    const pulseMessages = [
      '⚡ Hourly Discipline Check: Stay locked in! Check your schedule & progress in XLOCK.',
      '🎯 Focus Check: How is your discipline this hour? Tap to review your day.',
      '⚔️ Arena Pulse: Keep momentum. Check in on your daily goals now.',
      '🛡️ Time Awareness: Another hour conquered. Open XLOCK and stay on track.',
      '🔥 Habit Check: Have you stayed consistent and logged your progress? Open XLOCK.',
    ];

    for (int h = 7; h <= 23; h++) {
      final notifId = 8100 + h;
      var scheduledDate = DateTime(now.year, now.month, now.day, h, 0);
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      final msg = pulseMessages[h % pulseMessages.length];

      try {
        await _notificationsPlugin!.cancel(notifId);
      } catch (_) {}

      try {
        await _notificationsPlugin!.zonedSchedule(
          notifId,
          '⚡ Hourly Check-In',
          msg,
          tz.TZDateTime.from(scheduledDate, tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {
        try {
          await _notificationsPlugin!.zonedSchedule(
            notifId,
            '⚡ Hourly Check-In',
            msg,
            tz.TZDateTime.from(scheduledDate, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (_) {}
      }
    }
  }

  Future<void> schedulePillarNudgeNotifications() async {
    if (_notificationsPlugin == null) return;

    const androidDetails = AndroidNotificationDetails(
      'xlock_pillars_v1',
      'Pillar Reminders',
      channelDescription: 'Reminders for unlogged discipline pillars',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final now = DateTime.now();
    final nudges = [
      {'id': 8001, 'hour': 10, 'minute': 0, 'title': '🌅 Morning Consecration Pending', 'body': 'Win the morning! Have you finished and logged your morning routine?'},
      {'id': 8002, 'hour': 13, 'minute': 30, 'title': '🎯 Deep Work & Focus Pending', 'body': 'Sharpen your mind. Complete a Pomodoro focus block or log reading pages.'},
      {'id': 8003, 'hour': 16, 'minute': 30, 'title': '💪 Physical Training Pending', 'body': 'Keep your physical standard high. Log your pushups, reps, or Gym Mode split.'},
      {'id': 8004, 'hour': 19, 'minute': 30, 'title': '🙏 Spiritual Pillar Pending', 'body': 'Take 5 quiet minutes to consecrate the day in prayer and scripture.'},
      {'id': 8005, 'hour': 21, 'minute': 30, 'title': '🌙 Nightly Check-In & To-Do', 'body': 'Log today\'s custom reflection and set your top focus items for tomorrow.'},
    ];

    for (final nudge in nudges) {
      final notifId = nudge['id'] as int;
      final hour = nudge['hour'] as int;
      final minute = nudge['minute'] as int;

      var scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      try {
        await _notificationsPlugin!.zonedSchedule(
          notifId,
          nudge['title'] as String,
          nudge['body'] as String,
          tz.TZDateTime.from(scheduledDate, tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        debugPrint('Error scheduling pillar nudge: $e');
      }
    }
  }

  DateTime? _lastSyncTime;

  Future<void> syncAllAlarmsAndReminders({bool force = false}) async {
    final now = DateTime.now();
    if (!force && _lastSyncTime != null && now.difference(_lastSyncTime!).inMinutes < 10) {
      return; // Skip redundant platform channel spam
    }
    _lastSyncTime = now;
    // 0. Ensure all customScheduleItems are registered into _customReminders
    for (final item in schedule.customScheduleItems) {
      final itemId = item['id']?.toString() ?? '';
      if (itemId.isNotEmpty && !_customReminders.any((r) => r.id == itemId)) {
        final timeStr = item['timeString'] ?? item['time'] ?? '12:00 PM';
        final intervalStr = item['interval']?.toString() ?? '';
        final int interval = int.tryParse(intervalStr) ?? 0;
        final rem = CustomReminderItem(
          id: itemId,
          title: item['title'] ?? 'Scheduled Event',
          timeString: timeStr,
          frequency: item['frequency'] ?? 'Daily',
          customDays: item['customDays'] != null && item['customDays'].toString().isNotEmpty
              ? item['customDays'].toString().split(',').where((e) => e.isNotEmpty).toList()
              : null,
          intervalMinutes: interval,
          soundPath: (item['soundPath']?.toString().isNotEmpty == true)
              ? item['soundPath']
              : 'assets/sounds/reminder_ping.wav',
          color: item['color'] ?? 'showerBlue',
          description: item['description'] ?? item['desc'],
        );
        _customReminders.add(rem);
      }
    }

    // 1. Anchor alarms
    await updateScheduleAnchors();

    // 2. Custom alarms
    for (final alarm in _customAlarms) {
      if (alarm.isEnabled) {
        await syncAlarmWithDevice(alarm);
      }
    }

    // 3. Custom reminders
    for (final cr in _customReminders) {
      await syncReminderWithDevice(cr);
    }

    // 4. Hydration reminders
    await scheduleHydrationReminders();

    // 5. Hourly check-in pulses
    await scheduleHourlyPulses();

    // 6. Pillar nudge alerts
    await schedulePillarNudgeNotifications();
  }

  Map<String, List<String>> _completedScheduleItemsByDate = {};
  Map<String, List<String>> get completedScheduleItemsByDate => _completedScheduleItemsByDate;

  bool isScheduleItemCompleted(String dateStr, String itemId) {
    final list = _completedScheduleItemsByDate[dateStr];
    return list != null && list.contains(itemId);
  }

  void toggleScheduleItemCompleted(String dateStr, String itemId) {
    final list = List<String>.from(_completedScheduleItemsByDate[dateStr] ?? []);
    if (list.contains(itemId)) {
      list.remove(itemId);
    } else {
      list.add(itemId);
    }
    _completedScheduleItemsByDate[dateStr] = list;
    _saveAll();
    notifyListeners();
  }

  List<dynamic> get jobApplications => [];
  FlutterLocalNotificationsPlugin? _notificationsPlugin;
  FlutterLocalNotificationsPlugin? get notificationsPlugin => _notificationsPlugin;

  void setNotificationsPlugin(dynamic plugin, {bool syncImmediately = true}) {
    if (plugin is FlutterLocalNotificationsPlugin) {
      _notificationsPlugin = plugin;
      if (syncImmediately) {
        syncAllAlarmsAndReminders();
      }
    }
  }

  Future<void> performBackgroundWork() async {
    if (_notificationsPlugin != null) {
      final now = DateTime.now();
      final prefs = _prefs ?? await SharedPreferences.getInstance();

      // 1. Hourly check-in pulse check (7 AM - 11 PM)
      if (schedule.hourlyPulsesEnabled && now.hour >= 7 && now.hour <= 23) {
        final lastPulse = prefs.getInt('last_hourly_pulse_hour') ?? -1;
        if (lastPulse != now.hour) {
          await prefs.setInt('last_hourly_pulse_hour', now.hour);
          const pulseMsgs = [
            'Stay locked in. Open XLOCK to track your progress & schedule.',
            'How was this past hour? Keep your standards high and stay on track.',
            'Consistency is king. Check in on your reps, habits, and tasks in XLOCK.',
            'Another hour won. Check your daily timeline in XLOCK.',
            'Discipline equals freedom. Review your schedule & check off completed blocks.',
          ];
          final msg = pulseMsgs[now.hour % pulseMsgs.length];
          try {
            await _notificationsPlugin!.show(
              8000 + now.hour,
              '⚡ Hourly Check-In',
              msg,
              const NotificationDetails(
                android: AndroidNotificationDetails(
                  'xlock_pulses_v2',
                  'Hourly Pulses',
                  channelDescription: 'Hourly time awareness and vibration pulses',
                  importance: Importance.max,
                  priority: Priority.max,
                  playSound: true,
                  enableVibration: true,
                ),
              ),
            );
          } catch (_) {}
        }
      }

      // 2. Hydration reminder check (every 2 hours: 8, 10, 12, 14, 16, 18, 20, 22)
      if (schedule.waterRemindersEnabled) {
        const hydrationHours = [8, 10, 12, 14, 16, 18, 20, 22];
        if (hydrationHours.contains(now.hour)) {
          final lastWater = prefs.getInt('last_water_reminder_hour') ?? -1;
          if (lastWater != now.hour) {
            await prefs.setInt('last_water_reminder_hour', now.hour);
            try {
              await _notificationsPlugin!.show(
                7500 + now.hour,
                '💧 Hydration Reminder',
                'Time to drink a glass of water. Stay locked in and energized!',
                const NotificationDetails(
                  android: AndroidNotificationDetails(
                    'xlock_water_v2',
                    'Hydration Reminders',
                    channelDescription: 'Every 2 hours hydration reminders during waking hours',
                    importance: Importance.max,
                    priority: Priority.max,
                    playSound: true,
                    sound: RawResourceAndroidNotificationSound('water_reminder'),
                    enableVibration: true,
                  ),
                ),
              );
            } catch (_) {}
          }
        }
      }

      // 3. Dynamic coaching engine notifications
      try {
        await CoachingEngine(this).checkAndSendCoachingDeviceNotifications(_notificationsPlugin!);
      } catch (e) {
        debugPrint('Coaching notification error in background: $e');
      }

      // 4. Pillar reminders
      try {
        await schedulePillarNudgeNotifications();
      } catch (_) {}
    }
    checkDayTransition();
  }

  Future<void> syncReminderWithDevice(CustomReminderItem reminder) async {
    final int notifId = (reminder.id.hashCode.abs() % 80000) + 20000;
    
    // Stop any previously scheduled alarms or notifications across all slots for this reminder
    for (int i = 0; i <= 6; i++) {
      try {
        await Alarm.stop(notifId + i);
      } catch (_) {}
    }

    if (_notificationsPlugin != null) {
      try {
        await _notificationsPlugin!.cancel(notifId);
        for (int i = 1; i <= 6; i++) {
          await _notificationsPlugin!.cancel(notifId + i);
          await _notificationsPlugin!.cancel(notifId + 100000 + i);
        }
      } catch (_) {}
    }

    if (!reminder.isEnabled) return;

    final now = DateTime.now();
    final sound = (reminder.soundPath != null &&
            reminder.soundPath!.isNotEmpty &&
            reminder.soundPath!.startsWith('assets/'))
        ? reminder.soundPath!
        : 'assets/sounds/sharp_ping.wav';

    // High priority Android notification details
    const androidDetails = AndroidNotificationDetails(
      'xlock_reminders_v2',
      'XLOCK Reminders & Alarms',
      channelDescription: 'Daily reminders, schedule alerts, and recurring alarms',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);

    // 1. Interval-based reminders (e.g. every 15m, 30m, 45m, 60m, 90m, 120m)
    if (reminder.intervalMinutes > 0) {
      final int interval = reminder.intervalMinutes.clamp(5, 720);
      const int maxSlots = 5;

      for (int slot = 1; slot <= maxSlots; slot++) {
        final slotTime = now.add(Duration(minutes: interval * slot));
        final aId = notifId + slot;
        final nId = notifId + 100000 + slot;

        // Arm native persistent alarm with STOP button
        try {
          await Alarm.set(
            alarmSettings: AlarmSettings(
              id: aId,
              dateTime: slotTime,
              assetAudioPath: sound,
              volumeSettings: VolumeSettings.fixed(
                volume: schedule.customAlarmVolume.clamp(0.2, 1.0),
                volumeEnforced: true,
              ),
              notificationSettings: NotificationSettings(
                title: '🔔 ${reminder.title}',
                body: (reminder.description?.isNotEmpty == true)
                    ? reminder.description!
                    : 'Scheduled interval alert (${reminder.intervalMinutes}m)',
                stopButton: 'STOP',
              ),
              loopAudio: true,
              vibrate: true,
              warningNotificationOnKill: false,
            ),
          );
        } catch (e) {
          debugPrint('Error setting interval alarm slot $slot: $e');
        }

        // Arm local notification (separate ID range prevents PendingIntent collisions)
        if (_notificationsPlugin != null) {
          final reminderPayload = jsonEncode({
            'title': reminder.title,
            'time': reminder.timeString,
            'description': reminder.description ?? '',
          });

          try {
            await _notificationsPlugin!.zonedSchedule(
              nId,
              reminder.title.isNotEmpty ? '🔔 ${reminder.title}' : '🔔 XLOCK Reminder',
              (reminder.description?.isNotEmpty == true)
                  ? reminder.description!
                  : 'Scheduled interval alert (${reminder.intervalMinutes}m)',
              tz.TZDateTime.from(slotTime, tz.local),
              details,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
              payload: reminderPayload,
            );
          } catch (_) {
            try {
              await _notificationsPlugin!.zonedSchedule(
                nId,
                reminder.title.isNotEmpty ? '🔔 ${reminder.title}' : '🔔 XLOCK Reminder',
                (reminder.description?.isNotEmpty == true)
                    ? reminder.description!
                    : 'Scheduled interval alert (${reminder.intervalMinutes}m)',
                tz.TZDateTime.from(slotTime, tz.local),
                details,
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
                payload: reminderPayload,
              );
            } catch (_) {}
          }
        }
      }
      return;
    }

    // 2. Specific time recurring reminders (e.g. "08:00 AM", "02:30 PM")
    final nextTime = _getNextOccurrence(
      reminder.timeString,
      frequency: reminder.frequency,
      customDays: reminder.customDays,
    );
    if (nextTime == null) return;

    final int maxDays = (reminder.frequency == 'Once') ? 1 : 7;
    DateTime targetDt = nextTime;

    for (int slot = 0; slot < maxDays; slot++) {
      if (slot > 0) {
        final candidate = _getNextOccurrence(
          reminder.timeString,
          frequency: reminder.frequency,
          customDays: reminder.customDays,
          fromTime: targetDt,
        );
        if (candidate == null) break;
        targetDt = candidate;
      }

      final aId = notifId + slot;
      final nId = notifId + 100000 + slot;

      // Native persistent alarm that rings outside app until user taps STOP
      try {
        await Alarm.set(
          alarmSettings: AlarmSettings(
            id: aId,
            dateTime: targetDt,
            assetAudioPath: sound,
            volumeSettings: VolumeSettings.fixed(
              volume: schedule.customAlarmVolume.clamp(0.2, 1.0),
              volumeEnforced: true,
            ),
            notificationSettings: NotificationSettings(
              title: '🔔 ${reminder.title}',
              body: (reminder.description?.isNotEmpty == true)
                  ? reminder.description!
                  : 'Scheduled reminder for ${reminder.timeString}',
              stopButton: 'STOP',
            ),
            loopAudio: true,
            vibrate: true,
            warningNotificationOnKill: false,
          ),
        );
      } catch (e) {
        debugPrint('Error setting alarm audio for reminder slot $slot: $e');
      }

      // Local notification with payload to show description modal on tap
      if (_notificationsPlugin != null) {
        final specificPayload = jsonEncode({
          'title': reminder.title,
          'time': reminder.timeString,
          'description': reminder.description ?? '',
        });

        try {
          await _notificationsPlugin!.zonedSchedule(
            nId,
            reminder.title.isNotEmpty ? '🔔 ${reminder.title}' : '🔔 XLOCK Reminder',
            (reminder.description?.isNotEmpty == true)
                ? reminder.description!
                : 'Scheduled reminder for ${reminder.timeString}',
            tz.TZDateTime.from(targetDt, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            payload: specificPayload,
          );
        } catch (_) {
          try {
            await _notificationsPlugin!.zonedSchedule(
              nId,
              reminder.title.isNotEmpty ? '🔔 ${reminder.title}' : '🔔 XLOCK Reminder',
              (reminder.description?.isNotEmpty == true)
                  ? reminder.description!
                  : 'Scheduled reminder for ${reminder.timeString}',
              tz.TZDateTime.from(targetDt, tz.local),
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
              payload: specificPayload,
            );
          } catch (_) {}
        }
      }
    }
  }

  Map<String, String>? getScheduleItemDetailsForAlarm(int alarmId, String alarmTitle) {
    // 1. Check custom reminders
    for (final rem in _customReminders) {
      final int notifId = (rem.id.hashCode.abs() % 80000) + 20000;
      final int aId = (rem.id.hashCode.abs() % 90000) + 10000;
      if (alarmId == notifId || alarmId == aId || (alarmId >= notifId && alarmId <= notifId + 40) || alarmTitle.contains(rem.title)) {
        return {
          'title': rem.title,
          'time': rem.timeString,
          'description': rem.description ?? '',
        };
      }
    }
    // 2. Check custom schedule items
    for (final item in schedule.customScheduleItems) {
      final title = item['title'] ?? '';
      if (title.isNotEmpty && alarmTitle.contains(title)) {
        return {
          'title': title,
          'time': item['timeString'] ?? item['time'] ?? '',
          'description': item['description'] ?? item['desc'] ?? '',
        };
      }
    }
    return null;
  }

  Future<void> rescheduleNextReminderAlarm(int alarmId) async {
    for (final reminder in _customReminders) {
      final int notifId = (reminder.id.hashCode.abs() % 80000) + 20000;
      final int aId = (reminder.id.hashCode.abs() % 90000) + 10000;
      if (alarmId == notifId || alarmId == aId || (alarmId >= notifId && alarmId <= notifId + 40)) {
        if (!reminder.isEnabled) return;
        await syncReminderWithDevice(reminder);
        break;
      }
    }
  }

  bool get needsDailySkillSelection => false;
  
  // --- Restored Phase 3 properties ---
  BookTracker _bookTracker = BookTracker();
  List<CompletedBook> _completedBooks = [];
  
  BookTracker get bookTracker => _bookTracker;
  List<dynamic> get completedBooks => _completedBooks;

  List<LearningSkill> _learningSkills = [];
  List<LearningSkill> get learningSkills => _learningSkills;
  List<LearningSkill> get getTodaySkills {
    if (_todaySelectedSkillIds.isEmpty) return _learningSkills;
    final filtered = _learningSkills.where((s) => _todaySelectedSkillIds.contains(s.id)).toList();
    return filtered.isNotEmpty ? filtered : _learningSkills;
  }

  void addLearningSkill(dynamic skillOrName, [dynamic colorValue]) {
    String newId;
    if (skillOrName is LearningSkill) {
      newId = skillOrName.id;
      _learningSkills.add(skillOrName);
    } else {
      final name = skillOrName?.toString().trim() ?? '';
      if (name.isEmpty) return;
      final color = colorValue is int ? colorValue : const Color(0xFF00E5FF).value;
      newId = DateTime.now().millisecondsSinceEpoch.toString();
      _learningSkills.add(LearningSkill(
        id: newId,
        name: name,
        colorValue: color,
      ));
    }
    if (!_todaySelectedSkillIds.contains(newId)) {
      _todaySelectedSkillIds.add(newId);
    }
    final skillName = skillOrName is LearningSkill ? skillOrName.name : skillOrName.toString().trim();
    if (!profile.skills.contains(skillName)) {
      profile.skills.add(skillName);
    }
    _saveAll();
    notifyListeners();
  }

  bool incrementSkillProgress(String id, dynamic journalNote) {
    final idx = _learningSkills.indexWhere((s) => s.id == id);
    if (idx == -1) return false;
    final skill = _learningSkills[idx];
    if (skill.lastLoggedDate == todayString) {
      return false; // strictly max 1 log per day
    }
    skill.progressPercent += 1;
    skill.lastLoggedDate = todayString;
    skill.logs.insert(0, SkillProgressLog(
      dateTimeIso: DateTime.now().toIso8601String(),
      journalNote: journalNote?.toString() ?? '',
    ));
    todayLog.mentalCheckIn = true;
    _saveAll();
    notifyListeners();
    return true;
  }

  void removeLearningSkill(dynamic id) {
    final strId = id.toString();
    final skill = _learningSkills.firstWhere((s) => s.id == strId, orElse: () => LearningSkill(id: '', name: '', colorValue: 0));
    if (skill.name.isNotEmpty) {
      profile.skills.remove(skill.name);
    }
    _learningSkills.removeWhere((s) => s.id == strId);
    _todaySelectedSkillIds.remove(strId);
    _saveAll();
    notifyListeners();
  }

  void updateLearningSkill(dynamic id, [dynamic name, dynamic colorValue]) {
    final idx = _learningSkills.indexWhere((s) => s.id == id.toString());
    if (idx != -1) {
      if (name != null) _learningSkills[idx].name = name.toString().trim();
      if (colorValue is int) _learningSkills[idx].colorValue = colorValue;
      _saveAll();
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> _userBooks = [];
  List<Map<String, dynamic>> get userBooks => _userBooks;

  void addNewBook(String title, {int totalPages = 0, int targetMinutes = 30}) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final newBook = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': trimmed,
      'totalPages': totalPages,
      'targetMinutes': targetMinutes,
      'pagesRead': 0,
      'minutesRead': 0,
      'addedDate': todayString,
    };
    _userBooks.add(newBook);
    _bookTracker.title = trimmed;
    _bookTracker.totalPages = totalPages;
    _bookTracker.currentTargetMinutes = targetMinutes;
    _saveAll();
    notifyListeners();
  }

  void selectActiveBook(String title, int totalPages, int targetMinutes) {
    _bookTracker.title = title;
    _bookTracker.totalPages = totalPages;
    _bookTracker.currentTargetMinutes = targetMinutes;
    _saveAll();
    notifyListeners();
  }
  
  void logBookReading(dynamic mins, dynamic pages, {String? reflection}) {
    final int m = mins is int ? mins : (int.tryParse(mins.toString()) ?? 0);
    final int p = pages is int ? pages : (int.tryParse(pages.toString()) ?? 0);
    
    _bookTracker.todayMinutesRead += m;
    _bookTracker.todayPagesRead += p;
    _bookTracker.totalPagesRead += p;
    _bookTracker.lastReadDate = todayString;
    
    todayLog.readingMinutes += m;
    todayLog.readingPages += p;
    todayLog.mentalCheckIn = true;

    final idx = _userBooks.indexWhere((b) => b['title'] == _bookTracker.title);
    if (idx != -1) {
      _userBooks[idx]['pagesRead'] = ((_userBooks[idx]['pagesRead'] as int? ?? 0) + p);
      _userBooks[idx]['minutesRead'] = ((_userBooks[idx]['minutesRead'] as int? ?? 0) + m);
    }
    
    if (_bookTracker.todayMinutesRead >= _bookTracker.currentTargetMinutes && !_bookTracker.isCompletedToday) {
      _bookTracker.isCompletedToday = true;
      _bookTracker.consecutiveDaysCompleted++;
      if (_bookTracker.consecutiveDaysCompleted % 7 == 0) {
        _bookTracker.progressTarget();
      }
    }
    
    _bookTracker.sessions.add(ReadingSession(
      dateString: todayString,
      minutes: mins,
      pages: pages,
      bookTitle: _bookTracker.title,
      reflection: reflection,
    ));
    
    _saveAll();
    notifyListeners();
  }

  void toggleMentalCheckIn() {
    todayLog.mentalCheckIn = !todayLog.mentalCheckIn;
    _saveAll();
    notifyListeners();
  }

  void markBookCompleted([dynamic arg1]) {
    if (_bookTracker.title != null && _bookTracker.title!.isNotEmpty) {
      _completedBooks.add(CompletedBook(
        title: _bookTracker.title!,
        dateCompleted: todayString,
        totalPagesRead: _bookTracker.totalPagesRead,
        targetMinutes: _bookTracker.currentTargetMinutes,
        sessions: List.from(_bookTracker.sessions),
      ));
      
      // Reset for new book
      _bookTracker = BookTracker(
        currentTargetMinutes: _bookTracker.currentTargetMinutes, // keep the habit difficulty
        consecutiveDaysCompleted: _bookTracker.consecutiveDaysCompleted,
      );
      _saveAll();
      notifyListeners();
    }
  }

  void updateBookDetails(String title, int pages) {
    _bookTracker.title = title;
    _bookTracker.totalPages = pages;
    _saveAll();
    notifyListeners();
  }
  
  void markFeatureTourComplete([dynamic arg]) {}
  List<dynamic> get prayerRequests => [];
  List<CustomAlarmItem> _customAlarms = [];
  List<CustomReminderItem> _customReminders = [];
  
  List<CustomAlarmItem> get customAlarms => _customAlarms;
  List<CustomReminderItem> get customReminders => _customReminders;

  Future<void> addCustomAlarm({
    String? title,
    String? timeString,
    String? frequency,
    List<String>? customDays,
    String? soundPath,
    bool? isCutSegment,
    int? startOffsetSeconds,
    int? endOffsetSeconds,
  }) async {
    final newAlarm = CustomAlarmItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title ?? 'Custom Alarm',
      timeString: timeString ?? '07:00 AM',
      frequency: frequency ?? 'Daily',
      customDays: customDays,
      soundPath: soundPath,
      isCutSegment: isCutSegment ?? false,
      startOffsetSeconds: startOffsetSeconds ?? 0,
      endOffsetSeconds: endOffsetSeconds ?? 0,
    );
    _customAlarms.add(newAlarm);
    await syncAlarmWithDevice(newAlarm);
    await _saveAll();
    notifyListeners();
  }

  Future<void> toggleCustomAlarm(String id) async {
    final idx = _customAlarms.indexWhere((a) => a.id == id);
    if (idx != -1) {
      _customAlarms[idx].isEnabled = !_customAlarms[idx].isEnabled;
      await syncAlarmWithDevice(_customAlarms[idx]);
      await _saveAll();
      notifyListeners();
    }
  }

  Future<void> deleteCustomAlarm(String id) async {
    final int alarmId = (id.hashCode.abs() % 90000) + 10000;
    try {
      await Alarm.stop(alarmId);
    } catch (_) {}
    _customAlarms.removeWhere((a) => a.id == id);
    await _saveAll();
    notifyListeners();
  }

  Future<void> addCustomReminder({
    String? title,
    String? timeString,
    String? frequency,
    List<String>? customDays,
    int? intervalMinutes,
    String? soundPath,
    int? durationMinutes,
    String? color,
    String? description,
  }) async {
    final reminder = CustomReminderItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title ?? 'Custom Reminder',
      timeString: timeString ?? '08:00 AM',
      frequency: frequency ?? 'Daily',
      customDays: customDays,
      intervalMinutes: intervalMinutes ?? 0,
      soundPath: soundPath,
      color: color ?? 'showerBlue',
      description: description,
    );
    _customReminders.add(reminder);
    await syncReminderWithDevice(reminder);

    schedule.customScheduleItems.add({
      'id': reminder.id,
      'title': title ?? 'Reminder',
      'time': timeString ?? '12:00 PM',
      'frequency': frequency ?? 'Daily',
      'customDays': customDays?.join(',') ?? '',
      'soundPath': soundPath ?? '',
      'color': color ?? 'showerBlue',
      'duration': durationMinutes?.toString() ?? '',
      'interval': intervalMinutes?.toString() ?? '',
      'description': description ?? '',
    });

    await _saveAll();
    notifyListeners();
  }

  Future<void> toggleCustomReminder(String id) async {
    final idx = _customReminders.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _customReminders[idx].isEnabled = !_customReminders[idx].isEnabled;
      await syncReminderWithDevice(_customReminders[idx]);
      await _saveAll();
      notifyListeners();
    }
  }

  Future<void> deleteCustomReminderItem(String id) async {
    if (_notificationsPlugin != null) {
      final int notifId = (id.hashCode.abs() % 90000) + 20000;
      try {
        await _notificationsPlugin!.cancel(notifId);
      } catch (_) {}
    }
    _customReminders.removeWhere((r) => r.id == id);
    await _saveAll();
    notifyListeners();
  }

  // --- Restored Phase 2 properties ---
  List<dynamic> _nextDayTodos = [];
  List<dynamic> _customDailyLogs = [];
  
  List<dynamic> get customGoalChecks => [];
  List<dynamic> get customDailyLogsHistory => _customDailyLogs;
  List<dynamic> get nextDayTodos => _nextDayTodos;
  
  List<dynamic> get todayCustomDailyLogs => _customDailyLogs.where((l) => l.dateString == todayString).toList();

  NextDayToDoList getOrCreateTomorrowTodoList() {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final tomorrowStr = _formatDate(tomorrow);
    NextDayToDoList? targetList;
    for (final item in _nextDayTodos) {
      if (item is NextDayToDoList && item.targetDateString == tomorrowStr) {
        targetList = item;
        break;
      }
    }
    if (targetList == null) {
      targetList = NextDayToDoList(
        targetDateString: tomorrowStr,
        createdTimestamp: DateTime.now().toIso8601String(),
        items: [],
      );
      _nextDayTodos.add(targetList);
    }

    // Persist uncompleted tasks: carry over uncompleted items from past/current lists
    bool carriedOver = false;
    for (final item in _nextDayTodos) {
      if (item is NextDayToDoList && item.targetDateString != tomorrowStr) {
        for (final todo in item.items) {
          if (!todo.isCompleted) {
            final alreadyPresent = targetList.items.any((t) => t.id == todo.id || t.text.trim() == todo.text.trim());
            if (!alreadyPresent) {
              targetList.items.add(NextDayToDoItem(
                id: todo.id,
                text: todo.text,
                isCompleted: false,
              ));
              carriedOver = true;
            }
          }
        }
      }
    }
    if (carriedOver) {
      _saveAll();
    }
    return targetList;
  }

  void addTomorrowTodo(String text) {
    if (text.trim().isEmpty) return;
    final list = getOrCreateTomorrowTodoList();
    list.items.add(NextDayToDoItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text.trim(),
      isCompleted: false,
    ));
    _saveAll();
    notifyListeners();
  }

  void toggleTomorrowTodo(String itemId) {
    final list = getOrCreateTomorrowTodoList();
    final item = list.items.firstWhere((i) => i.id == itemId, orElse: () => NextDayToDoItem(id: '', text: ''));
    if (item.id.isNotEmpty) {
      item.isCompleted = !item.isCompleted;
      for (final l in _nextDayTodos) {
        if (l is NextDayToDoList) {
          for (final t in l.items) {
            if (t.id == itemId || t.text.trim() == item.text.trim()) {
              t.isCompleted = item.isCompleted;
            }
          }
        }
      }
      _saveAll();
      notifyListeners();
    }
  }

  void deleteTomorrowTodo(String itemId) {
    final list = getOrCreateTomorrowTodoList();
    list.items.removeWhere((i) => i.id == itemId);
    for (final l in _nextDayTodos) {
      if (l is NextDayToDoList) {
        l.items.removeWhere((i) => i.id == itemId);
      }
    }
    _saveAll();
    notifyListeners();
  }

  Future<void> saveNextDayTodo(dynamic todoList) async {
    _nextDayTodos.add(todoList);
    _saveAll();
    notifyListeners();
  }
  
  Future<void> saveCustomDailyLog(dynamic log) async {
    if (log != null) {
      _customDailyLogs.removeWhere((l) => l.id == log.id);
      _customDailyLogs.insert(0, log);
      await _saveAll();
      notifyListeners();
    }
  }

  List<dynamic> get dailyAssessments => [];

  // --- Restored Phase 3 physical metrics methods ---
  void addWaterBottle([int delta = 1]) {
    todayLog.waterBottles = (todayLog.waterBottles + delta).clamp(0, 50);
    _saveAll();
    notifyListeners();
  }

  void addWaterSachet([int delta = 1]) {
    todayLog.waterSachets = (todayLog.waterSachets + delta).clamp(0, 50);
    _saveAll();
    notifyListeners();
  }

  void addCustomBodyMetric(String metric) {
    if (!todayLog.customBodyMetrics.containsKey(metric)) {
      todayLog.customBodyMetrics[metric] = 0;
      _saveAll();
      notifyListeners();
    }
  }

  void incrementCustomBodyMetric(String metric, [dynamic val]) {
    int amount = val is int ? val : 1;
    int current = todayLog.customBodyMetrics[metric] ?? 0;
    todayLog.customBodyMetrics[metric] = current + amount;
    _saveAll();
    notifyListeners();
  }
  
  void updateDumbbellSetsAndReps(int sets, int reps) {
    todayLog.dumbbellSets = sets;
    todayLog.dumbbellRepsPerSet = reps;
    todayLog.dumbbellReps = sets * reps;
    _saveAll();
    notifyListeners();
  }
  
  void updateBodyTrackingFlags({bool? pushups, bool? handGrips, bool? dailyReps}) {
    if (pushups != null) profile.trackPushups = pushups;
    if (handGrips != null) profile.trackHandGrips = handGrips;
    if (dailyReps != null) profile.trackDailyReps = dailyReps;
    _saveAll();
    notifyListeners();
  }
  
  bool _hideQuickSuggestions = false;
  bool get hideQuickSuggestions => _hideQuickSuggestions;
  void setHideQuickSuggestions(bool val) {
    _hideQuickSuggestions = val;
    _saveAll();
    notifyListeners();
  }

  List<Map<String, dynamic>> _customExtraMetrics = [];
  List<dynamic> get customExtraMetrics => _customExtraMetrics;

  void addCustomExtraMetric(String name, int target, String unit) {
    _customExtraMetrics.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': name,
      'targetReps': target,
      'currentReps': 0,
      'unit': unit,
    });
    if (!todayLog.customBodyMetrics.containsKey(name)) {
      todayLog.customBodyMetrics[name] = 0;
    }
    todayLog.physicalCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void logCustomExtraMetricProgress(String id, int delta) {
    final idx = _customExtraMetrics.indexWhere((m) => m['id'] == id);
    if (idx != -1) {
      final current = _customExtraMetrics[idx]['currentReps'] as int? ?? 0;
      final nextVal = (current + delta).clamp(0, 99999);
      _customExtraMetrics[idx]['currentReps'] = nextVal;
      final title = _customExtraMetrics[idx]['title'] as String;
      todayLog.customBodyMetrics[title] = nextVal;
      todayLog.physicalCheckIn = true;
      _saveAll();
      notifyListeners();
    }
  }

  void deleteCustomExtraMetric(String id) {
    final idx = _customExtraMetrics.indexWhere((m) => m['id'] == id);
    if (idx != -1) {
      final title = _customExtraMetrics[idx]['title'] as String?;
      if (title != null) {
        todayLog.customBodyMetrics.remove(title);
      }
      _customExtraMetrics.removeAt(idx);
      _saveAll();
      notifyListeners();
    }
  }

  void updateCustomExtraMetric(String id, String name, int target, String unit) {
    final idx = _customExtraMetrics.indexWhere((m) => m['id'] == id);
    if (idx != -1) {
      final oldTitle = _customExtraMetrics[idx]['title'] as String;
      _customExtraMetrics[idx]['title'] = name;
      _customExtraMetrics[idx]['targetReps'] = target;
      _customExtraMetrics[idx]['unit'] = unit;
      if (todayLog.customBodyMetrics.containsKey(oldTitle)) {
        final val = todayLog.customBodyMetrics.remove(oldTitle) ?? 0;
        todayLog.customBodyMetrics[name] = val;
      }
      _saveAll();
      notifyListeners();
    }
  }

  void completeDailyEvaluation([dynamic data]) {
    _lastEvaluationDate = todayString;
    _prefs?.setString('lastEvaluationDate', todayString);
    todayLog.dailyEvaluationCompleted = true;
    _saveAll();
    notifyListeners();
  }
  
  void logMorningPrayer([dynamic time]) {
    todayLog.spiritualCheckIn = true;
    _saveAll();
    notifyListeners();
  }

  void logWakeUp(String time) {
    todayLog.wokeUp = true;
    todayLog.wakeTime = time;
    _saveAll();
    notifyListeners();
  }

  void logSleepTime(String time) {
    todayLog.slept = true;
    todayLog.sleepTime = time;
    _saveAll();
    notifyListeners();
  }

  Future<void> resetAppData() async {
    await _prefs?.clear();
    _lastEvaluationDate = null;
    _lastActiveDate = null;
    hasSeenOnboarding = false;
    currentStreak = 0;
    spiritualStreak = 0;
    recoveryCleanStreak = 0;
    profile = UserProfile.defaultUser();
    schedule = ScheduleConfig();
    morningRoutine = MorningRoutineItem.defaultItems();
    dailyHistory = [];
    spiritualHistory = [];
    recoveryHistory = [];
    _nextDayTodos = [];
    _customDailyLogs = [];
    _customExtraMetrics = [];
    _customAlarms = [];
    _customReminders = [];
    _foodHistory = [];
    _userBooks = [];
    _learningSkills = [];
    _bookTracker = BookTracker();
    _completedBooks = [];
    _completedScheduleItemsByDate = {};
    _deletedScheduleItemsByDate = {};
    await _saveAll();
    notifyListeners();
  }
}