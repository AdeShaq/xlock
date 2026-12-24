import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xlock/data/app_repository.dart';
import 'package:xlock/data/backup_crypto.dart';
import 'package:xlock/widgets/backup_passphrase_dialog.dart';

const passphrase = 'correct horse battery é';

/// A plain backup, as written by versions that did not encrypt exports.
const oldBackup = '{"version":"4.0","owner":"Ada","exportDate":"2026-07-20T08:00:00.000",'
    '"currentStreak":9,"spiritualStreak":4,"recoveryCleanStreak":12,'
    '"profile":{"name":"Ada","recoveryPin":"4821"},'
    '"morningRoutine":[],"dailyHistory":[],"vaultFiles":[],"recoveryHistory":[]}';

/// Made outside the app with Python's argon2-cffi and cryptography packages, so
/// it fails if the file format or key settings change without a new version.
const version1Backup =
    '{"format": "xlock-encrypted-backup", "version": 1, "salt": "AAECAwQFBgcICQoLDA0ODw==", "nonce": "ZGVmZ2hpamtsbW5v", "data": "ToRDNtyepNENUrHUkJXkPvRzoCb6Cgg1RrpLX5YcMWRfyPPqIF8c6EFrrNJ5Pwp0qfUuMA=="}';

/// Leaves google_fonts downloads pending, because a failed download fails the test.
class _PendingHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _PendingHttpClient();
}

class _PendingHttpClient extends Fake implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => Completer<HttpClientRequest>().future;
}

AppRepository repositoryWithData() => AppRepository()
  ..currentStreak = 9
  ..spiritualStreak = 4
  ..recoveryCleanStreak = 12
  ..profile.name = 'Ada'
  ..profile.recoveryPin = '4821'
  ..schedule.wakeTime = '05:15 AM';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _PendingHttpOverrides();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('encrypted backups', () {
    test('restore with the right passphrase', () async {
      final backup = await repositoryWithData().exportEncryptedBackup(passphrase);
      final restored = AppRepository();

      expect(restored.restoreFromBackupJson(await BackupCrypto.decrypt(backup, passphrase)), isTrue);
      expect(restored.currentStreak, 9);
      expect(restored.spiritualStreak, 4);
      expect(restored.recoveryCleanStreak, 12);
      expect(restored.profile.name, 'Ada');
      expect(restored.profile.recoveryPin, '4821');
      expect(restored.schedule.wakeTime, '05:15 AM');
    });

    test('contain only the encryption fields', () async {
      final backup = await repositoryWithData().exportEncryptedBackup(passphrase);

      expect(BackupCrypto.isEncrypted(backup), isTrue);
      expect((jsonDecode(backup) as Map).keys, ['format', 'version', 'salt', 'nonce', 'data']);
      // Quotes can't occur in base64, so this can't match the ciphertext by chance.
      expect(backup, isNot(contains('"Ada"')));
    });

    test('use a new salt and nonce every time', () async {
      final a = jsonDecode(await BackupCrypto.encrypt('same', passphrase)) as Map;
      final b = jsonDecode(await BackupCrypto.encrypt('same', passphrase)) as Map;

      expect(a['salt'], isNot(b['salt']));
      expect(a['nonce'], isNot(b['nonce']));
    });

    test('reject a wrong passphrase, changed data and an unknown version', () async {
      final backup = await BackupCrypto.encrypt('secret', passphrase);
      final map = jsonDecode(backup) as Map<String, dynamic>;
      final data = base64Decode(map['data'] as String);
      data[0] ^= 1;
      final failure = throwsA(isA<BackupDecryptException>());

      await expectLater(BackupCrypto.decrypt(backup, 'wrong passphrase'), failure);
      await expectLater(BackupCrypto.decrypt(jsonEncode({...map, 'data': base64Encode(data)}), passphrase), failure);
      await expectLater(BackupCrypto.decrypt(jsonEncode({...map, 'version': 2}), passphrase), failure);
    });

    test('open a version 1 file made by other libraries', () async {
      expect(await BackupCrypto.decrypt(version1Backup, passphrase), '{"version":"4.0","currentStreak":21}');
    });

    test('are not restored without decrypting first', () {
      final repository = repositoryWithData();

      expect(repository.restoreFromBackupJson(version1Backup), isFalse);
      expect(repository.currentStreak, 9);
    });
  });

  group('dialogs', () {
    /// Pumps a button that runs [action], then taps it.
    Future<void> open(WidgetTester tester, Future<void> Function(BuildContext) action) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(onPressed: () => action(context), child: const Text('open')),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pump(const Duration(seconds: 1));
    }

    /// Lets the encryption isolate finish, then rebuilds until [done].
    Future<void> waitFor(WidgetTester tester, bool Function() done) async {
      for (var i = 0; i < 200 && !done(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(done(), isTrue);
    }

    testWidgets('old plain backups restore without asking for a passphrase', (tester) async {
      final repository = AppRepository();
      bool? result;
      await open(tester, (context) async => result = await restoreBackupContent(context, repository, oldBackup));

      expect(find.byType(AlertDialog), findsNothing);
      expect(result, isTrue);
      expect(repository.currentStreak, 9);
      expect(repository.recoveryCleanStreak, 12);
      expect(repository.profile.recoveryPin, '4821');
    });

    testWidgets('export warns about a lost passphrase and checks the input', (tester) async {
      String? backup;
      await open(tester, (context) async => backup = await showEncryptBackupDialog(context, repositoryWithData()));
      expect(find.textContaining('A lost passphrase cannot be recovered'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'short');
      await tester.tap(find.text('EXPORT'));
      await tester.pump();
      expect(find.text('Use at least 12 characters'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, passphrase);
      await tester.enterText(find.byType(TextField).last, 'something else');
      await tester.tap(find.text('EXPORT'));
      await tester.pump();
      expect(find.text('The passphrases don\'t match'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, passphrase);
      await tester.tap(find.text('EXPORT'));
      await waitFor(tester, () => backup != null);
      expect(BackupCrypto.isEncrypted(backup!), isTrue);
    });

    testWidgets('restore lets the user retry a wrong passphrase', (tester) async {
      final repository = AppRepository();
      bool? result;
      await open(tester, (context) async => result = await restoreBackupContent(context, repository, version1Backup));

      await tester.enterText(find.byType(TextField), 'wrong passphrase');
      await tester.tap(find.text('RESTORE'));
      await waitFor(tester, () => find.textContaining('Wrong passphrase').evaluate().isNotEmpty);
      expect(repository.currentStreak, 0);

      await tester.enterText(find.byType(TextField), passphrase);
      await tester.tap(find.text('RESTORE'));
      await waitFor(tester, () => result != null);
      expect(result, isTrue);
      expect(repository.currentStreak, 21);
    });

    testWidgets('cancelling a restore changes nothing', (tester) async {
      final repository = repositoryWithData();
      bool? result = true;
      await open(tester, (context) async => result = await restoreBackupContent(context, repository, version1Backup));
      await tester.tap(find.text('CANCEL'));
      await tester.pumpAndSettle();

      expect(result, isNull);
      expect(repository.currentStreak, 9);
    });
  });
}
