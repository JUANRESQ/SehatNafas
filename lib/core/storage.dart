import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStore {
  static const _s = FlutterSecureStorage();
  static const _kToken = "token";

  static Future<void> saveToken(String token) => _s.write(key: _kToken, value: token);
  static Future<String?> getToken() => _s.read(key: _kToken);
  static Future<void> clear() => _s.deleteAll();
}
