import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LocalIdentityStore {
  LocalIdentityStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  static const _emailKey = 'email_identity';
  static const _legacyPhoneKey = 'normalized_phone';
  final FlutterSecureStorage _storage;
  Future<void> saveEmail(String email) =>
      _storage.write(key: _emailKey, value: email);
  Future<String?> readEmail() => _storage.read(key: _emailKey);
  Future<void> clear() async {
    await _storage.delete(key: _emailKey);
    await _storage.delete(key: _legacyPhoneKey);
  }
}
