import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xlock/data/app_repository.dart';
import 'package:xlock/models/daily_log.dart';
import 'package:xlock/services/home_widget_sync.dart';

const _streaks = 'com.shadrach.xlock.xlock.AppWidgetProvider';
const _body = 'com.shadrach.xlock.xlock.BodyWidgetProvider';

String _day(int daysAgo) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - daysAgo)
      .toIso8601String()
      .substring(0, 10);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final stored = <String, Object?>{};
  final refreshed = <String>[];

  /// A repository loaded from storage, with focus and prayer done on the two
  /// days before today and a five-day clean streak.
  Future<AppRepository> loadRepository() async {
    SharedPreferences.setMockInitialValues({
      'streak_v3_clean': true,
      'demo_data_purged_v4': true,
      'recoveryCleanStreak': 5,
      'spiritualHistory': '[]',
      'dailyHistory': jsonEncode([
        for (final i in [1, 2])
          DailyLog(
            dateString: _day(i),
            mentalCheckIn: true,
            spiritualCheckIn: true,
          ).toJson(),
        // Day 3 is missing, so this older day must not count.
        DailyLog(dateString: _day(4), mentalCheckIn: true).toJson(),
      ]),
    });
    final repository = AppRepository();
    await repository.init(isBackground: true);
    return repository;
  }

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    stored.clear();
    refreshed.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'),
            (call) async {
      switch (call.method) {
        case 'saveWidgetData':
          final id = call.arguments['id'] as String;
          final data = call.arguments['data'];
          data == null ? stored.remove(id) : stored[id] = data;
        case 'updateWidget':
          refreshed.add(call.arguments['qualifiedAndroidName'] as String);
        case 'getWidgetData':
          return stored[call.arguments['id']];
      }
      return true;
    });
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('writes stored values under the keys the widgets read', () async {
    await HomeWidgetSync(await loadRepository()).sync();

    expect(stored, {
      'mentalStreak': 2,
      'spiritualStreak': 2,
      'recoveryStreak': 5,
      'waterBottles': 0,
      'pushups': 0,
    });
    expect(refreshed, [_streaks, _body]);
  });

  test('refreshes the matching widget when a value changes', () async {
    final repository = await loadRepository();
    final sync = HomeWidgetSync(repository)..start();
    await sync.sync();
    refreshed.clear();

    repository.logMentalFocusSession();
    await pumpEventQueue();
    expect(stored['mentalStreak'], 3);
    expect(refreshed, [_streaks]);
    refreshed.clear();

    repository.logRecoveryDay(clean: false);
    await pumpEventQueue();
    expect(stored['recoveryStreak'], 0);

    repository.addWaterBottle(2);
    repository.incrementPushups(20);
    await pumpEventQueue();
    expect(stored['waterBottles'], 2);
    expect(stored['pushups'], 20);
    expect(refreshed.last, _body);
  });

  test('does not refresh when nothing the widgets show has changed', () async {
    final repository = await loadRepository();
    final sync = HomeWidgetSync(repository)..start();
    await sync.sync();
    refreshed.clear();

    await repository.saveAll();
    await pumpEventQueue();
    expect(refreshed, isEmpty);
  });

  test('removes the recovery streak while it is locked with a PIN', () async {
    final repository = await loadRepository();
    final sync = HomeWidgetSync(repository)..start();
    await sync.sync();

    repository.setRecoveryLockedWithPin(true);
    await pumpEventQueue();
    expect(stored.containsKey('recoveryStreak'), isFalse);

    repository.setRecoveryLockedWithPin(false);
    await pumpEventQueue();
    expect(stored['recoveryStreak'], 5);
  });

  test('sends nothing before the repository has loaded', () async {
    await HomeWidgetSync(AppRepository()).sync();
    expect(stored, isEmpty);
    expect(refreshed, isEmpty);
  });

  test('does nothing on other platforms', () async {
    final repository = await loadRepository();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    HomeWidgetSync(repository).start();
    await repository.saveAll();
    await pumpEventQueue();
    expect(refreshed, isEmpty);
  });
}
