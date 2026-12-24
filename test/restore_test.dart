import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xlock/data/app_repository.dart';
import 'package:xlock/models/daily_log.dart';
import 'package:xlock/models/morning_routine.dart';
import 'package:xlock/models/recovery_log.dart';
import 'package:xlock/models/vault_file.dart';

VaultFileItem vaultFile(String id, String name) => VaultFileItem(
      id: id,
      name: name,
      typeString: 'Document',
      tag: 'General',
      sizeString: '1 MB',
      dateAdded: '2026-07-01',
    );

/// A backup in the format the app exports, holding two days of data.
Map<String, dynamic> backup({String exportDate = '2026-07-02T08:00:00.000'}) => {
      'version': '4.0',
      'exportDate': exportDate,
      'currentStreak': 9,
      'morningRoutine': [
        MorningRoutineItem(
          id: 'pushups',
          title: 'My pushups',
          subtitle: '',
          isCompleted: true,
          hasRepCounter: true,
          currentReps: 30,
          targetReps: 50,
        ).toJson(),
      ],
      'dailyHistory': [
        (DailyLog(dateString: '2026-07-01', pushupReps: 40)..mood = 'calm').toJson(),
        DailyLog(dateString: '2026-07-02', spiritualCheckIn: true).toJson(),
      ],
      'recoveryHistory': [
        RecoveryLogEntry(dateString: '2026-07-02', haltTriggers: ['Tired']).toJson(),
        RecoveryLogEntry(dateString: '2026-07-01', isCleanDay: false, hadSlip: true).toJson(),
      ],
      'vaultFiles': [vaultFile('a', 'passport.pdf').toJson()],
    };

/// Leaves out the empty log the app adds for today whenever it saves.
List<DailyLog> pastDays(AppRepository repository) =>
    repository.dailyHistory.where((d) => d.dateString != repository.todayString).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('restores histories, morning routine and vault files', () {
    final repository = AppRepository();

    expect(repository.restoreFromBackupJson(jsonEncode(backup())), isTrue);
    expect(repository.currentStreak, 9);
    expect(pastDays(repository).map((d) => d.dateString), ['2026-07-01', '2026-07-02']);
    expect(repository.dailyHistory.first.pushupReps, 40);
    expect(repository.dailyHistory.first.mood, 'calm');
    expect(repository.recoveryHistory.map((r) => r.dateString), ['2026-07-02', '2026-07-01']);
    expect(repository.recoveryHistory.first.haltTriggers, ['Tired']);
    expect(repository.recoveryHistory.last.hadSlip, isTrue);
    expect(repository.morningRoutine.single.title, 'My pushups');
    expect(repository.vaultFiles.single.name, 'passport.pdf');
  });

  test('restored data is saved for the next launch', () async {
    final repository = AppRepository()..restoreFromBackupJson(jsonEncode(backup()));
    await repository.saveAll();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('dailyHistory'), allOf(contains('2026-07-01'), contains('2026-07-02')));
    expect(jsonDecode(prefs.getString('recoveryHistory')!), hasLength(2));
    expect(jsonDecode(prefs.getString('vaultFiles')!), hasLength(1));
    expect(jsonDecode(prefs.getString('morningRoutine')!), hasLength(1));
  });

  test('keeps days and files that are not in the backup', () {
    final repository = AppRepository()
      ..dailyHistory = [
        DailyLog(dateString: '2026-07-02'),
        DailyLog(dateString: '2026-07-03', pushupReps: 12),
      ]
      ..recoveryHistory = [RecoveryLogEntry(dateString: '2026-07-03')]
      ..vaultFiles = [vaultFile('a', 'old name.pdf'), vaultFile('b', 'visa.pdf')]
      ..restoreFromBackupJson(jsonEncode(backup()));

    expect(pastDays(repository).map((d) => d.dateString), ['2026-07-01', '2026-07-02', '2026-07-03']);
    expect(repository.dailyHistory[1].spiritualCheckIn, isTrue);
    expect(repository.dailyHistory[2].pushupReps, 12);
    expect(repository.recoveryHistory.map((r) => r.dateString), ['2026-07-03', '2026-07-02', '2026-07-01']);
    expect(repository.vaultFiles.map((v) => v.name), ['passport.pdf', 'visa.pdf']);
  });

  test('morning routine progress only carries over on the day of the export', () {
    final older = AppRepository()..restoreFromBackupJson(jsonEncode(backup()));
    expect(older.morningRoutine.single.isCompleted, isFalse);
    expect(older.morningRoutine.single.currentReps, 0);
    expect(older.morningRoutine.single.targetReps, 50);

    final now = DateTime.now().toIso8601String();
    final sameDay = AppRepository()..restoreFromBackupJson(jsonEncode(backup(exportDate: now)));
    expect(sameDay.morningRoutine.single.isCompleted, isTrue);
    expect(sameDay.morningRoutine.single.currentReps, 30);
  });

  test('a damaged backup changes nothing', () {
    final repository = AppRepository()..currentStreak = 3;
    final routine = repository.morningRoutine;

    expect(repository.restoreFromBackupJson(jsonEncode({...backup(), 'vaultFiles': 'damaged'})), isFalse);
    expect(repository.currentStreak, 3);
    expect(repository.dailyHistory, isEmpty);
    expect(repository.morningRoutine, same(routine));
  });

  test('a backup without the histories leaves them alone', () {
    final repository = AppRepository()..dailyHistory = [DailyLog(dateString: '2026-07-03')];
    final routine = repository.morningRoutine;

    expect(repository.restoreFromBackupJson('{"version":"4.0","currentStreak":5}'), isTrue);
    expect(repository.currentStreak, 5);
    expect(pastDays(repository), hasLength(1));
    expect(repository.morningRoutine, same(routine));
  });
}
