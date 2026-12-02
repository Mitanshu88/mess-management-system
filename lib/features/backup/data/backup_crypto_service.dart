import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

/// AES-256-GCM + PBKDF2-HMAC-SHA256 encrypted backup archive helper.
class BackupCryptoService {
  BackupCryptoService({this.pbkdf2Iterations = 100000});

  final int pbkdf2Iterations;

  static const String formatVersion = 'ARMESS_BAK_V1';
  final AesGcm _aesGcm = AesGcm.with256bits();

  Future<SecretKey> _deriveKey(String passphrase, List<int> salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: pbkdf2Iterations,
      bits: 256,
    );
    return pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
  }

  /// Encrypts raw SQLite database bytes into a self-contained JSON envelope.
  Future<Uint8List> encryptDatabaseBytes({
    required Uint8List plainSqliteBytes,
    required String passphrase,
    required int schemaVersion,
  }) async {
    if (passphrase.trim().length < 8) {
      throw ArgumentError(
        'Backup passphrase must be at least 8 characters long.',
      );
    }

    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final nonce = _aesGcm.newNonce();
    final key = await _deriveKey(passphrase, salt);

    final plainSha256 = crypto.sha256.convert(plainSqliteBytes).toString();
    final aad = utf8.encode('$formatVersion|$schemaVersion|$plainSha256');

    final secretBox = await _aesGcm.encrypt(
      plainSqliteBytes,
      secretKey: key,
      nonce: nonce,
      aad: aad,
    );

    final envelope = <String, Object?>{
      'format': formatVersion,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': pbkdf2Iterations,
      'cipher': 'AES-256-GCM',
      'schemaVersion': schemaVersion,
      'plainSha256': plainSha256,
      'salt': base64Encode(salt),
      'nonce': base64Encode(secretBox.nonce),
      'mac': base64Encode(secretBox.mac.bytes),
      'ciphertext': base64Encode(secretBox.cipherText),
      'createdAtUtc': DateTime.now().toUtc().toIso8601String(),
    };

    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }

  /// Decrypts and authenticates an encrypted backup envelope.
  Future<({Uint8List sqliteBytes, int schemaVersion, String plainSha256})>
      decryptDatabaseBytes({
    required Uint8List encryptedBytes,
    required String passphrase,
  }) async {
    final map =
        jsonDecode(utf8.decode(encryptedBytes)) as Map<String, dynamic>;
    if (map['format'] != formatVersion) {
      throw StateError('Unsupported backup format: ${map['format']}');
    }

    final iterations = (map['iterations'] as num).toInt();
    final schemaVersion = (map['schemaVersion'] as num).toInt();
    final plainSha256 = map['plainSha256'] as String;
    final salt = base64Decode(map['salt'] as String);
    final nonce = base64Decode(map['nonce'] as String);
    final macBytes = base64Decode(map['mac'] as String);
    final cipherText = base64Decode(map['ciphertext'] as String);

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );

    final aad = utf8.encode('$formatVersion|$schemaVersion|$plainSha256');
    final secretBox = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    final plainBytes = Uint8List.fromList(
      await _aesGcm.decrypt(secretBox, secretKey: key, aad: aad),
    );

    final actualSha = crypto.sha256.convert(plainBytes).toString();
    if (actualSha != plainSha256) {
      throw StateError('Decrypted database SHA-256 checksum mismatch.');
    }

    return (
      sqliteBytes: plainBytes,
      schemaVersion: schemaVersion,
      plainSha256: plainSha256,
    );
  }
}
