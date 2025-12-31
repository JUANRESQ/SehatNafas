import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/storage.dart';

class PredictApi {
  Future<Map<String, dynamic>> predictWav({
    required String wavPath,
    required bool saveHistory,
  }) async {
    final token = await SecureStore.getToken();
    if (token == null || token.isEmpty) {
      throw Exception("Token kosong. Silakan login ulang.");
    }

    final url = Uri.parse("${ApiConst.baseUrl}/analysis/predict"); // endpoint backend kamu

    final req = http.MultipartRequest("POST", url);
    req.headers["Accept"] = "application/json";
    req.headers["Authorization"] = "Bearer $token";

    req.fields["save_history"] = saveHistory ? "true" : "false";
    req.files.add(await http.MultipartFile.fromPath("file", wavPath));

    final streamed = await req.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception(body);
    }

    return jsonDecode(body) as Map<String, dynamic>;
  }
}
