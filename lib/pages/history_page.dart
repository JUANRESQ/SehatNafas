import 'package:flutter/material.dart';
import '../api/analysis_api.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _api = AnalysisApi();
  bool _loading = true;
  String? _err;
  List<dynamic> _items = [];

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final data = await _api.history();
      setState(() => _items = data);
    } catch (e) {
      setState(() => _err = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("History")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? Center(child: Text(_err!))
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final it = _items[i] as Map<String, dynamic>;
                    return Card(
                      child: ListTile(
                        title: Text("${it["label"]}  (${it["confidence"]})"),
                        subtitle: Text("Waktu: ${it["created_at"]}"),
                      ),
                    );
                  },
                ),
    );
  }
}
