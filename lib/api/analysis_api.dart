import 'dart:convert';
import 'api_client.dart';

class AnalysisApi {
  final ApiClient _api = ApiClient();

  Future<List<dynamic>> history() async {
    final res = await _api.get("/analysis/history", auth: true);
    if (res.statusCode != 200) throw Exception(res.body);
    return jsonDecode(res.body) as List<dynamic>;
  }
}
