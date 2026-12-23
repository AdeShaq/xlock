import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xlock/data/app_repository.dart';
import 'package:xlock/screens/settings_screen.dart';
import 'package:xlock/widgets/morning_lockout_overlay.dart';

/// The lockout is switched off in AppRepository, so record the disarm call.
class _LockoutRepository extends AppRepository {
  bool disarmed = false;

  @override
  void triggerMorningLockout(bool active, {int? durationMinutes}) {
    if (!active) disarmed = true;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    for (final name in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });

  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<_LockoutRepository> openOverride(WidgetTester tester, {String? savedPin}) async {
    useTallScreen(tester);
    final repo = _LockoutRepository();
    await repo.init(isBackground: true);
    if (savedPin != null) repo.setMorningUnlockPin(savedPin);
    await tester.pumpWidget(MaterialApp(home: MorningLockoutOverlay(repository: repo)));
    await tester.tap(find.text('Emergency PIN Override'));
    await tester.pump(const Duration(milliseconds: 500));
    return repo;
  }

  test('the PIN is saved on the device, left out of backups and cleared by a reset', () async {
    final repo = AppRepository();
    await repo.init(isBackground: true);
    expect(repo.hasMorningUnlockPin, isFalse);
    expect(repo.checkMorningUnlockPin('2026'), isFalse);

    repo.setMorningUnlockPin('4831');
    final reloaded = AppRepository();
    await reloaded.init(isBackground: true);
    expect(reloaded.checkMorningUnlockPin('4831'), isTrue);
    expect(reloaded.checkMorningUnlockPin('2026'), isFalse);
    // Backups are built from the profile and schedule, so check those directly.
    expect(jsonEncode([reloaded.profile.toJson(), reloaded.schedule.toJson()]), isNot(contains('4831')));

    await reloaded.resetAppData();
    expect(reloaded.hasMorningUnlockPin, isFalse);
  });

  testWidgets('the old hardcoded PIN no longer disarms the lockout', (tester) async {
    final repo = await openOverride(tester, savedPin: '4831');

    await tester.enterText(find.byType(TextField), '2026');
    await tester.tap(find.text('Disarm Lockout'));
    await tester.pump();
    expect(repo.disarmed, isFalse);

    await tester.enterText(find.byType(TextField), '4831');
    await tester.tap(find.text('Disarm Lockout'));
    await tester.pump();
    expect(repo.disarmed, isTrue);
  });

  testWidgets('a user without a PIN chooses one from the lockout', (tester) async {
    final repo = await openOverride(tester);

    await tester.enterText(find.byType(TextField), '12');
    await tester.tap(find.text('Save & Disarm'));
    await tester.pump();
    expect(repo.disarmed, isFalse);
    expect(repo.hasMorningUnlockPin, isFalse);

    await tester.enterText(find.byType(TextField), '4831');
    await tester.tap(find.text('Save & Disarm'));
    await tester.pump();
    expect(repo.disarmed, isTrue);
    expect(repo.checkMorningUnlockPin('4831'), isTrue);
  });

  testWidgets('the PIN can be set from settings', (tester) async {
    useTallScreen(tester);
    final repo = AppRepository();
    await repo.init(isBackground: true);
    await tester.pumpWidget(MaterialApp(home: SettingsScreen(repository: repo, onRestartOnboarding: () {})));

    await tester.tap(find.text('Set PIN'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), '4831');
    await tester.tap(find.text('SAVE PIN'));
    await tester.pumpAndSettle();

    expect(repo.checkMorningUnlockPin('4831'), isTrue);
    expect(find.text('Change PIN'), findsOneWidget);
  });
}
