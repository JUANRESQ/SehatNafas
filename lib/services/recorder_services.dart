import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class RecorderService {
  final AudioRecorder _rec = AudioRecorder();
  bool _isRecording = false;

  bool get isRecording => _isRecording;

  Future<String> start() async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) throw Exception("Izin microphone ditolak");

    final ok = await _rec.hasPermission();
    if (!ok) throw Exception("Recorder tidak punya permission");

    if (_isRecording) return "";

    final dir = await getApplicationDocumentsDirectory();
    final path = "${dir.path}/record_${DateTime.now().millisecondsSinceEpoch}.wav";

    await _rec.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );

    _isRecording = true;
    return path;
  }

  Future<String> stop() async {
    if (!_isRecording) {
      throw Exception("Bad state: failed precondition (belum rekam)");
    }

    final path = await _rec.stop();
    _isRecording = false;

    if (path == null || path.isEmpty) throw Exception("Gagal stop recorder / path null");

    final f = File(path);
    if (!await f.exists()) throw Exception("File WAV tidak ditemukan");
    final len = await f.length();
    if (len < 1000) throw Exception("File WAV terlalu kecil / kosong");

    return path;
  }

  Future<void> dispose() async {
    await _rec.dispose();
  }
}
