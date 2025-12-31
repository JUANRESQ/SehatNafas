import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../core/constants.dart'; // ApiConst.baseUrl
import '../core/storage.dart';   // SecureStore
import 'history_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // ✅ record versi baru
  final AudioRecorder _recorder = AudioRecorder();

  bool _isRecording = false;
  bool _loading = false;
  bool _saveHistory = true;

  String _label = "-";
  double _confidence = 0.0;
  String? _message;

  String? _wavPath;

  Future<void> _logout() async {
    await SecureStore.clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HistoryPage()),
    );
  }

  Future<void> _startRecording() async {
    setState(() => _message = null);

    // Permission
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      setState(() => _message = "Permission microphone ditolak");
      return;
    }

    // Safety
    if (_isRecording) return;

    // ✅ cek permission recorder (record v6+)
    final ok = await _recorder.hasPermission();
    if (!ok) {
      setState(() => _message = "Recorder permission ditolak");
      return;
    }

    final dir = await getTemporaryDirectory();
    _wavPath = "${dir.path}/cough_${DateTime.now().millisecondsSinceEpoch}.wav";

    try {
      // ✅ API record terbaru: start(config, path)
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: _wavPath!,
      );

      setState(() {
        _isRecording = true;
        _message = "Merekam... klik lagi untuk STOP & proses";
      });
    } catch (e) {
      setState(() {
        _isRecording = false;
        _message = "Gagal start rekam: $e";
      });
    }
  }

  Future<void> _stopAndUpload() async {
    if (_loading) return;
    if (!_isRecording) return;

    setState(() {
      _loading = true;
      _message = "Stop & upload...";
    });

    String? stoppedPath;

    // ✅ stop record terbaru
    try {
      stoppedPath = await _recorder.stop();
    } catch (e) {
      setState(() {
        _isRecording = false;
        _loading = false;
        _message = "Stop error: $e";
      });
      return;
    }

    setState(() => _isRecording = false);

    try {
      final wavPath = stoppedPath ?? _wavPath;
      if (wavPath == null || wavPath.isEmpty) {
        throw Exception("File WAV tidak ditemukan");
      }

      final file = File(wavPath);
      if (!await file.exists()) {
        throw Exception("File WAV tidak ada: $wavPath");
      }

      final token = await SecureStore.getToken();
      if (token == null || token.isEmpty) {
        throw Exception("Token kosong. Login ulang.");
      }

      final uri = Uri.parse("${ApiConst.baseUrl}/analysis/predict");
      final request = http.MultipartRequest("POST", uri);

      request.headers["Authorization"] = "Bearer $token";
      request.headers["Accept"] = "application/json";

      request.fields["save_history"] = _saveHistory.toString();
      request.files.add(await http.MultipartFile.fromPath("file", wavPath));

      final response = await request.send();
      final body = await response.stream.bytesToString();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception("HTTP ${response.statusCode}: $body");
      }

      final data = jsonDecode(body) as Map<String, dynamic>;

      final label = (data["label"] ?? "-").toString();
      final conf = (data["confidence"] as num?)?.toDouble() ?? 0.0;
      final saved = data["saved"] == true;

      setState(() {
        _label = label;
        _confidence = conf;
        _message = saved
            ? "Hasil: $label (${conf.toStringAsFixed(4)}) • Tersimpan"
            : "Hasil: $label (${conf.toStringAsFixed(4)})";
      });
    } catch (e) {
      setState(() => _message = "Error: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onMainButtonPressed() async {
    if (_loading) return;
    if (_isRecording) {
      await _stopAndUpload();
    } else {
      await _startRecording();
    }
  }

  @override
  void dispose() {
    // ✅ record terbaru: dispose()
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final buttonText = _loading
        ? "Proses..."
        : (_isRecording ? "STOP & Proses" : "Mulai Rekam");

    return Scaffold(
      appBar: AppBar(
        title: const Text("SehatNafas"),
        actions: [
          IconButton(onPressed: _openHistory, icon: const Icon(Icons.history)),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Card(
                child: ListTile(
                  title: Text("Hasil: $_label"),
                  subtitle: Text("Confidence: ${_confidence.toStringAsFixed(4)}"),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                value: _saveHistory,
                onChanged: _loading ? null : (v) => setState(() => _saveHistory = v),
                title: const Text("Simpan ke history"),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _onMainButtonPressed,
                  child: Text(buttonText),
                ),
              ),
              const SizedBox(height: 16),
              if (_message != null)
                Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _message!.startsWith("Error") ? Colors.red : null,
                  ),
                ),
              const Spacer(),
              const Text(
                "MODE ONLINE: rekam WAV → upload → backend prediksi → tampilkan hasil.",
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
