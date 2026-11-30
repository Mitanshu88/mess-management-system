import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureSessionStorage {
  SecureSessionStorage({
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'mess_session_token';
  static const String _userIdKey = 'mess_session_user_id';
  static const String _sessionIdKey = 'mess_session_id';

  Future<void> saveSession({
    required String token,
    required String userId,
    required String sessionId,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userIdKey, value: userId);
    await _storage.write(key: _sessionIdKey, value: sessionId);
  }

  Future<StoredSession?> readSession() async {
    final values = await Future.wait([
      _storage.read(key: _tokenKey),
      _storage.read(key: _userIdKey),
      _storage.read(key: _sessionIdKey),
    ]);

    final token = values[0];
    final userId = values[1];
    final sessionId = values[2];

    if (token == null ||
        userId == null ||
        sessionId == null ||
        token.isEmpty ||
        userId.isEmpty ||
        sessionId.isEmpty) {
      return null;
    }

    return StoredSession(
      token: token,
      userId: userId,
      sessionId: sessionId,
    );
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userIdKey);
    await _storage.delete(key: _sessionIdKey);
  }
}

class StoredSession {
  const StoredSession({
    required this.token,
    required this.userId,
    required this.sessionId,
  });

  final String token;
  final String userId;
  final String sessionId;
}
