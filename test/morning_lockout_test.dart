import 'package:alarm/alarm.dart';
import 'package:alarm/service/alarm_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xlock/data/app_repository.dart';
import 'package:xlock/screens/alarms_screen.dart';
import 'package:xlock/screens/app_shell.dart';
import 'package:xlock/widgets/morning_lockout_overlay.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    for (final name in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });

  Future<AppRepository> restart() async {
    final repo = AppRepository();
    await repo.init();
    return repo;
  }

  Future<void> saveEnd(Duration fromNow) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('morningLockoutEnd', DateTime.now().add(fromNow).toIso8601String());
  }

  test('a running lockout survives an app restart', () async {
    (await restart()).triggerMorningLockout(true, durationMinutes: 30);

    final repo = await restart();
    expect(repo.isMorningLockoutActive, isTrue);
    final left = DateTime.parse(repo.morningLockoutEndTimeStr!).difference(DateTime.now());
    expect(left.inMinutes, inInclusiveRange(28, 30));

    repo.triggerMorningLockout(false);
    expect((await restart()).isMorningLockoutActive, isFalse);
  });

  test('ending the lockout early does not log the routine', () async {
    final repo = await restart();
    repo.triggerMorningLockout(true);
    repo.triggerMorningLockout(false);
    expect(repo.todayLog.morningRoutineLogged, isFalse);
  });

  test('a lockout that ran out while the app was closed logs the routine', () async {
    await saveEnd(Duration.zero);
    final repo = await restart();
    expect(repo.isMorningLockoutActive, isFalse);
    expect(repo.todayLog.morningRoutineLogged, isTrue);
  });

  test('a lockout left over from another day is dropped without logging today', () async {
    await saveEnd(const Duration(days: -2));
    final repo = await restart();
    expect(repo.isMorningLockoutActive, isFalse);
    expect(repo.todayLog.morningRoutineLogged, isFalse);
  });

  test('the lockout does not start once the routine is logged', () async {
    final repo = await restart();
    repo.toggleMorningRoutineLogged();
    repo.triggerMorningLockout(true);
    expect(repo.isMorningLockoutActive, isFalse);
  });

  Future<AppRepository> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await AlarmStorage.init();
    final repo = AppRepository();
    await repo.init(isBackground: true);
    repo.schedule.startupSoundEnabled = false;
    await tester.pumpWidget(MaterialApp(home: AppShell(repository: repo)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MorningLockoutOverlay), findsNothing);

    tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute(builder: (_) => AlarmsScreen(repository: repo)),
        );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return repo;
  }

  Future<void> expectLockoutThenEndIt(WidgetTester tester, AppRepository repo) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AlarmsScreen), findsNothing);
    expect(find.byType(MorningLockoutOverlay), findsOneWidget);

    repo.triggerMorningLockout(false);
    await tester.pump();
    expect(find.byType(MorningLockoutOverlay), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('stopping the wake-up alarm shows the lockout over any open screen', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'dev.flutter.pigeon.alarm.AlarmApi.stopAlarm',
      (_) async => const StandardMessageCodec().encodeMessage(<Object?>[null]),
    );
    final repo = await pumpShell(tester);

    Alarm.alarmRang(AlarmSettings(
      id: 1,
      dateTime: DateTime.now(),
      assetAudioPath: 'assets/sounds/timer_beep.wav',
      volumeSettings: const VolumeSettings.fixed(),
      notificationSettings: const NotificationSettings(title: 'Wake up', body: ''),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('STOP ALARM'));
    await expectLockoutThenEndIt(tester, repo);
  });

  testWidgets('the test button in the alarms hub shows the lockout', (tester) async {
    final repo = await pumpShell(tester);
    await tester.tap(find.byTooltip('Test 30-Min Morning Lockout'));
    await expectLockoutThenEndIt(tester, repo);
  });

  testWidgets('the lockout fits a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = AppRepository();
    await repo.init(isBackground: true);
    repo.triggerMorningLockout(true);
    await tester.pumpWidget(MaterialApp(home: MorningLockoutOverlay(repository: repo)));
    await tester.ensureVisible(find.text('Emergency PIN Override'));
    await tester.pump();
    await tester.tap(find.text('Emergency PIN Override'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Save & Disarm'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
