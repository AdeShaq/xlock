import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xlock/data/app_repository.dart';
import 'package:xlock/data/backup_crypto.dart';
import 'package:xlock/models/book_log.dart';
import 'package:xlock/models/custom_alarm.dart';
import 'package:xlock/models/custom_daily_log.dart';
import 'package:xlock/models/daily_log.dart';
import 'package:xlock/models/morning_routine.dart';
import 'package:xlock/models/next_day_todo.dart';
import 'package:xlock/models/prayer_log.dart';
import 'package:xlock/models/recovery_log.dart';
import 'package:xlock/models/schedule_config.dart';
import 'package:xlock/models/skill_tracker.dart';
import 'package:xlock/models/user_profile.dart';
import 'package:xlock/models/vault_file.dart';
import 'package:xlock/models/weekly_report.dart';
import 'package:xlock/models/workout_models.dart';

const passphrase = 'correct horse battery';
const day = '2026-07-01';

/// Saved by the app but left out of backups on purpose: state of this
/// installation rather than something the user logged.
const notInBackups = {
  'hasSeenOnboarding',
  'lastActiveDate',
  'lastEvaluationDate',
  'lastCreditedStreakDate',
  'hasUnreadWeeklyReport',
  'streak_v3_clean',
  'demo_data_purged_v4',
};

String list(List<Map<String, dynamic>> items) => jsonEncode(items);

/// One saved entry of every kind.
Map<String, Object> everything() => {
      'hasSeenOnboarding': true,
      'streak_v3_clean': true,
      'demo_data_purged_v4': true,
      'lastActiveDate': day,
      'lastEvaluationDate': day,
      'lastCreditedStreakDate': day,
      'hasUnreadWeeklyReport': true,
      'currentStreak': 9,
      'spiritualStreak': 4,
      'recoveryCleanStreak': 7,
      'creditedStreakDates': [day],
      'enabledPillars': ['focus', 'recovery'],
      'recoveryLockedWithPin': true,
      'hideQuickSuggestions': true,
      'pinnedWorkoutSplits': ['Legs'],
      'todaySelectedSkillIds': ['s1'],
      'lastActiveWorkoutSplit': 'Legs',
      'profile': jsonEncode((UserProfile.defaultUser()..name = 'Ada').toJson()),
      'schedule': jsonEncode(ScheduleConfig(wakeTime: '05:15 AM').toJson()),
      'morningRoutine': list([MorningRoutineItem(id: 'm', title: 'Stretch', subtitle: '').toJson()]),
      'dailyHistory': list([DailyLog(dateString: day, pushupReps: 20).toJson()]),
      'recoveryHistory': list([RecoveryLogEntry(dateString: day).toJson()]),
      'vaultFiles': list([
        VaultFileItem(id: 'v', name: 'a.pdf', typeString: 'ID', tag: 'x', sizeString: '1 MB', dateAdded: day).toJson(),
      ]),
      'spiritualHistory': list([
        SpiritualCheckInEntry(dateString: day, notes: 'Peace').toJson(),
        SpiritualCheckInEntry(dateString: day, bibleReadingLogged: true, bibleBook: 'John').toJson(),
      ]),
      'nextDayTodos': list([
        NextDayToDoList(
          targetDateString: day,
          createdTimestamp: day,
          items: [NextDayToDoItem(id: 't', text: 'Call mum')],
        ).toJson(),
      ]),
      'customDailyLogs': list([
        CustomDailyLog(id: 'l', dateString: day, timeString: '9:00', actuallyDid: 'Wrote', planNow: 'Rest').toJson(),
      ]),
      'weeklyReports': list([
        WeeklyReport(
          weekStartDate: day,
          weekEndDate: '2026-07-07',
          generatedDate: '2026-07-07',
          overallGrade: 'A',
          overallScore: 91,
          pillarScores: {'focus': 90},
          streakAtEnd: 9,
          streakDelta: 2,
          avgWaterIntake: 3.5,
          workoutCount: 3,
          focusSessionCount: 4,
          spiritualLogCount: 5,
          coachVerdict: 'Good',
          strengths: ['focus'],
          weaknesses: ['sleep'],
        ).toJson(),
      ]),
      'customAlarms': list([
        CustomAlarmItem(id: 'a', title: 'Gym', timeString: '06:00 AM', soundPath: 'assets/sounds/flee_alarm.wav').toJson(),
      ]),
      'customReminders': list([CustomReminderItem(id: 'r', title: 'Stand', timeString: '60m Interval').toJson()]),
      'completedScheduleItemsByDate': jsonEncode({day: ['x']}),
      'deletedScheduleItemsByDate': jsonEncode({day: ['y']}),
      'scheduleCustomOrder': jsonEncode({day: ['x', 'z']}),
      'foodHistory': list([{'food': 'Rice', 'desc': 'Rice', 'time': '1:00 PM', 'date': day}]),
      'customExtraMetrics': list([{'id': 'e', 'title': 'Planks', 'targetReps': 3, 'currentReps': 1, 'unit': 'sets'}]),
      'customWorkoutRoutines': list([{'id': 'w', 'name': 'Home', 'exerciseNames': ['Squat'], 'createdAt': day}]),
      'workoutHistory': list([workout(day, 60).toJson()]),
      'bookTracker': jsonEncode(BookTracker(title: 'Dune', totalPages: 600, totalPagesRead: 80).toJson()),
      'completedBooks': list([
        CompletedBook(title: 'Emma', dateCompleted: day, totalPagesRead: 400, targetMinutes: 30).toJson(),
      ]),
      'userBooks': list([{'id': 'b', 'title': 'Dune', 'totalPages': 600}]),
      'learningSkills': list([
        LearningSkill(
          id: 's1',
          name: 'Piano',
          progressPercent: 12,
          colorValue: 0xFF00E5FF,
          logs: [SkillProgressLog(dateTimeIso: day, journalNote: 'Scales')],
        ).toJson(),
      ]),
    };

WorkoutSession workout(String date, double weight) => WorkoutSession(
      id: 'w-$date',
      dateString: date,
      splitName: 'Legs',
      exercises: [
        ExerciseLog(exerciseId: 'squat', name: 'Squat', category: 'legs', sets: [SetLog(weight: weight, reps: 8)]),
      ],
    );

/// What the app has saved, with JSON decoded and today's automatic log left out.
Future<Map<String, Object?>> savedData(AppRepository repository) async {
  await repository.saveAll();
  final prefs = await SharedPreferences.getInstance();
  return {
    for (final key in prefs.getKeys().difference(notInBackups))
      key: switch (prefs.get(key)) {
        final String text when text.startsWith('[') || text.startsWith('{') => jsonDecode(text) is List
            ? (jsonDecode(text) as List)
                .where((item) => item is! Map || item['dateString'] != repository.todayString)
                .toList()
            : jsonDecode(text),
        final value => value,
      },
  };
}

Future<AppRepository> launch(Map<String, Object> saved) async {
  SharedPreferences.setMockInitialValues(saved);
  final repository = AppRepository();
  await repository.init(isBackground: true);
  return repository;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('everything the app saves comes back on a new phone', () async {
    final oldPhone = await launch(everything());
    final before = await savedData(oldPhone);
    // Fails when the app starts saving something new: add it to everything()
    // and to the backup, or to notInBackups.
    expect(before.keys.toSet(), everything().keys.toSet().difference(notInBackups));
    final backup = await oldPhone.exportEncryptedBackup(passphrase);

    SharedPreferences.setMockInitialValues({});
    final newPhone = AppRepository();
    expect(newPhone.restoreFromBackupJson(await BackupCrypto.decrypt(backup, passphrase)), isTrue);
    final after = await savedData(newPhone);

    for (final key in before.keys) {
      expect(after[key], before[key], reason: key);
    }
  });

  test('entries on this phone that are not in the backup stay', () async {
    final backup = await BackupCrypto.decrypt(
      await (await launch(everything())).exportEncryptedBackup(passphrase),
      passphrase,
    );
    final repository = await launch({
      'workoutHistory': list([workout(day, 10).toJson(), workout('2026-07-05', 70).toJson()]),
      'foodHistory': list([{'food': 'Beans', 'time': '8:00 AM', 'date': '2026-07-05'}]),
      'customAlarms': list([CustomAlarmItem(id: 'mine', title: 'Mine', timeString: '08:00 AM').toJson()]),
      'creditedStreakDates': ['2026-07-05'],
    });
    final restored = AppRepository()
      ..workoutHistory.addAll(repository.workoutHistory)
      ..foodHistory.addAll(repository.foodHistory)
      ..customAlarms.addAll(repository.customAlarms)
      ..creditedStreakDates.addAll(repository.creditedStreakDates);

    expect(restored.restoreFromBackupJson(backup), isTrue);
    expect(restored.workoutHistory.map((w) => w.dateString), [day, '2026-07-05']);
    expect(restored.workoutHistory.first.exercises.single.sets.single.weight, 60);
    expect(restored.foodHistory.map((f) => f['food']), ['Beans', 'Rice']);
    expect(restored.customAlarms.map((a) => a.id), ['a', 'mine']);
    expect(restored.creditedStreakDates, {day, '2026-07-05'});
  });

  test('sounds missing on this phone fall back to the default', () {
    final sound = File('${Directory.systemTemp.createTempSync().path}/song.mp3')..writeAsStringSync('');
    addTearDown(() => sound.parent.deleteSync(recursive: true));
    Map<String, dynamic> alarm(String id, String path) =>
        CustomAlarmItem(id: id, title: id, timeString: '06:00 AM', soundPath: path).toJson();
    final repository = AppRepository();

    expect(
      repository.restoreFromBackupJson(jsonEncode({
        'version': '4.0',
        'schedule': {'wakeAlarmSoundPath': '/old/phone/wake.mp3'},
        'customAlarms': [
          alarm('gone', '/old/phone/song.mp3'),
          alarm('here', sound.path),
          alarm('built-in', 'assets/sounds/flee_alarm.wav'),
        ],
      })),
      isTrue,
    );
    expect(repository.customAlarms.map((a) => a.soundPath), [null, sound.path, 'assets/sounds/flee_alarm.wav']);
    expect(repository.schedule.wakeAlarmSoundPath, isNull);
  });

  test('older backups leave the data they do not contain alone', () {
    final repository = AppRepository()
      ..workoutHistory.add(workout(day, 60))
      ..bookTracker.title = 'Dune';

    expect(repository.restoreFromBackupJson('{"version":"4.0","currentStreak":5}'), isTrue);
    expect(repository.workoutHistory, hasLength(1));
    expect(repository.bookTracker.title, 'Dune');
    expect(repository.enabledPillars, ['focus', 'faith', 'body']);
  });
}
