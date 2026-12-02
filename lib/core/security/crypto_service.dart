import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for storing/loading symmetric field encryption & HMAC keys.
abstract class KeyMaterialStore {
  Future<String?> readKey(String keyName);
  Future<void> writeKey(String keyName, String base64Value);
}

class SecureStorageKeyMaterialStore implements KeyMaterialStore {
  SecureStorageKeyMaterialStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readKey(String keyName) => _storage.read(key: keyName);

  @override
  Future<void> writeKey(String keyName, String base64Value) =>
      _storage.write(key: keyName, value: base64Value);
}

/// Provides AES-256-GCM field-level encryption and HMAC-SHA256 blind indexing.
class CryptoService {
  CryptoService({KeyMaterialStore? keyStore})
      : _keyStore = keyStore ?? SecureStorageKeyMaterialStore();

  final KeyMaterialStore _keyStore;

  static const String _aesKeyName = 'armess_field_aes256_key_v1';
  static const String _hmacKeyName = 'armess_field_hmac_key_v1';

  final AesGcm _aesGcm = AesGcm.with256bits();
  final Hmac _hmac = Hmac.sha256();

  SecretKey? _cachedAesKey;
  SecretKey? _cachedHmacKey;

  Future<SecretKey> _getOrCreateKey(String name) async {
    final existing = await _keyStore.readKey(name);
    if (existing != null && existing.isNotEmpty) {
      return SecretKey(base64Decode(existing));
    }

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    await _keyStore.writeKey(name, base64Encode(bytes));
    return SecretKey(bytes);
  }

  Future<SecretKey> _getAesKey() async {
    return _cachedAesKey ??= await _getOrCreateKey(_aesKeyName);
  }

  Future<SecretKey> _getHmacKey() async {
    return _cachedHmacKey ??= await _getOrCreateKey(_hmacKeyName);
  }

  Future<String> encryptField(String plaintext) async {
    final key = await _getAesKey();
    final nonce = _aesGcm.newNonce();
    final secretBox = await _aesGcm.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      nonce: nonce,
    );

    return jsonEncode({
      'v': 1,
      'n': base64Encode(secretBox.nonce),
      'c': base64Encode(secretBox.cipherText),
      'm': base64Encode(secretBox.mac.bytes),
    });
  }

  Future<String> decryptField(String envelopeJson) async {
    final map = jsonDecode(envelopeJson) as Map<String, dynamic>;
    final key = await _getAesKey();

    final secretBox = SecretBox(
      base64Decode(map['c'] as String),
      nonce: base64Decode(map['n'] as String),
      mac: Mac(base64Decode(map['m'] as String)),
    );

    final clearBytes = await _aesGcm.decrypt(secretBox, secretKey: key);
    return utf8.decode(clearBytes);
  }

  Future<String> computeLookupHash(String value) async {
    final normalized = value.trim().toUpperCase();
    final key = await _getHmacKey();
    final mac = await _hmac.calculateMac(
      utf8.encode(normalized),
      secretKey: key,
    );
    return mac.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }
}
