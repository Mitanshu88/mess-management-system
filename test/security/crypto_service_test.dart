import 'package:armess_app/core/security/crypto_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryKeyStore implements KeyMaterialStore {
  final Map<String, String> _keys = {};

  @override
  Future<String?> readKey(String keyName) async => _keys[keyName];

  @override
  Future<void> writeKey(String keyName, String base64Value) async {
    _keys[keyName] = base64Value;
  }
}

void main() {
  late CryptoService crypto;

  setUp(() {
    crypto = CryptoService(keyStore: _InMemoryKeyStore());
  });

  test('AES-256-GCM encrypts and decrypts field values', () async {
    const secret = 'IC-45892-K';
    final encrypted1 = await crypto.encryptField(secret);
    final encrypted2 = await crypto.encryptField(secret);

    expect(encrypted1, isNot(equals(secret)));
    expect(encrypted1, isNot(equals(encrypted2)));
    expect(await crypto.decryptField(encrypted1), secret);
    expect(await crypto.decryptField(encrypted2), secret);
  });

  test('HMAC-SHA256 produces deterministic case-insensitive lookup hash',
      () async {
    final hash1 = await crypto.computeLookupHash('  ic-45892-k ');
    final hash2 = await crypto.computeLookupHash('IC-45892-K');

    expect(hash1, equals(hash2));
    expect(hash1.length, 64);
  });
}
