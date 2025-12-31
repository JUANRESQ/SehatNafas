import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/storage.dart';

class ApiClient {
  final http.Client _c = http.Client();

  Future<Map<String, String>> _headers({bool auth = false}) async {
    final h = <String, String>{
      "Accept": "application/json",
    };

    if (auth) {
      final token = await SecureStore.getToken();
      if (token != null && token.isNotEmpty) {
        h["Authorization"] = "Bearer $token";
      }
    }
    return h;
  }

  Future<http.Response> postJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = false,
  }) async {
    final url = Uri.parse("${ApiConst.baseUrl}$path"); // ✅ FIX DI SINI
    final headers = await _headers(auth: auth);
    headers["Content-Type"] = "application/json";
    return _c.post(url, headers: headers, body: jsonEncode(body));
  }

  Future<http.Response> postForm(
    String path,
    Map<String, String> body, {
    bool auth = false,
  }) async {
    final url = Uri.parse("${ApiConst.baseUrl}$path"); // ✅ FIX DI SINI
    final headers = await _headers(auth: auth);
    headers["Content-Type"] = "application/x-www-form-urlencoded";
    return _c.post(url, headers: headers, body: body);
  }

  Future<http.Response> get(String path, {bool auth = false}) async {
    final url = Uri.parse("${ApiConst.baseUrl}$path"); // ✅ FIX DI SINI
    return _c.get(url, headers: await _headers(auth: auth));
  }
}
