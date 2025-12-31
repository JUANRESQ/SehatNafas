import 'dart:convert';
import '../core/storage.dart';
import 'api_client.dart';

class AuthApi {
  final ApiClient _api = ApiClient();

  Future<void> register({
    required String nama,
    required String email,
    required String username,
    required String password,
  }) async {
    final res = await _api.postJson("/auth/register", {
      "nama": nama,
      "email": email,
      "username": username,
      "password": password,
    });

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(res.body);
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    // OAuth2 password flow => form-urlencoded
    final res = await _api.postForm("/auth/login", {
      "username": username,
      "password": password,
    });

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(res.body);
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final token = (data["access_token"] ?? data["token"])?.toString();

    if (token == null || token.isEmpty) {
      throw Exception("Token tidak ditemukan di response login");
    }

    await SecureStore.saveToken(token);
  }

  Future<void> logout() async {
    await SecureStore.clear();
  }
}
