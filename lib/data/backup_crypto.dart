import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart';

/// Thrown when an encrypted backup can't be opened. A wrong passphrase and a
/// damaged file look the same, because AES-GCM only reports that the check failed.
class BackupDecryptException implements Exception {
  const BackupDecryptException();
}

/// Passphrase encryption for backup files: Argon2id derives the key, and
/// AES-256-GCM encrypts the contents and detects changes to them.
///
/// The file is JSON: `{format, version, salt, nonce, data}`, where `data` is the
/// ciphertext followed by the 16-byte GCM tag. The key settings are fixed by
/// `version`, so changing them needs a new version that still opens this one.
class BackupCrypto {
  static const String _format = 'xlock-encrypted-backup';
  static const int _version = 1;
  static const int _saltLength = 16;
  static const int _nonceLength = 12;
  static const int _tagLength = 16;

  static const int minPassphraseLength = 12;

  static bool isEncrypted(String content) {
    try {
      final map = jsonDecode(content);
      return map is Map && map['format'] == _format;
    } catch (_) {
      return false;
    }
  }

  static Future<String> encrypt(String plainText, String passphrase) =>
      compute(_encrypt, (plainText, passphrase));

  /// Throws [BackupDecryptException] if the passphrase is wrong or the file is damaged.
  static Future<String> decrypt(String content, String passphrase) =>
      compute(_decrypt, (content, passphrase));

  static final AesGcm _cipher = DartAesGcm.with256bits();

  static Future<SecretKey> _deriveKey(String passphrase, List<int> salt) {
    // OWASP's Argon2id settings: 19 MiB of memory, 2 passes, 1 lane.
    const kdf = DartArgon2id(memory: 19456, iterations: 2, parallelism: 1, hashLength: 32);
    return kdf.deriveKey(secretKey: SecretKey(utf8.encode(passphrase)), nonce: salt);
  }

  static Future<String> _encrypt((String, String) args) async {
    final (plainText, passphrase) = args;
    final salt = SecretKeyData.random(length: _saltLength).bytes;
    final box = await _cipher.encrypt(
      utf8.encode(plainText),
      secretKey: await _deriveKey(passphrase, salt),
    );
    return jsonEncode({
      'format': _format,
      'version': _version,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'data': base64Encode(box.concatenation(nonce: false)),
    });
  }

  static Future<String> _decrypt((String, String) args) async {
    final (content, passphrase) = args;
    try {
      final map = jsonDecode(content) as Map<String, dynamic>;
      if (map['format'] != _format || map['version'] != _version) {
        throw const BackupDecryptException();
      }
      final nonce = base64Decode(map['nonce'] as String);
      final box = SecretBox.fromConcatenation(
        [...nonce, ...base64Decode(map['data'] as String)],
        nonceLength: _nonceLength,
        macLength: _tagLength,
      );
      final key = await _deriveKey(passphrase, base64Decode(map['salt'] as String));
      return utf8.decode(await _cipher.decrypt(box, secretKey: key));
    } catch (_) {
      throw const BackupDecryptException();
    }
  }
}
