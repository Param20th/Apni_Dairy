import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LocalIdentityStore {
  LocalIdentityStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  static const _legacyEmailKey = 'email_identity';
  static const _legacyPhoneKey = 'normalized_phone';
  final FlutterSecureStorage _storage;
  Future<void> clear() async {
    await _storage.delete(key: _legacyEmailKey);
    await _storage.delete(key: _legacyPhoneKey);
  }
}
