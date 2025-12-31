import 'dart:io';
import 'dart:typed_data';

import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart' as rec;
import 'package:tflite_flutter/tflite_flutter.dart';

class Predictor {
  static Interpreter? _interpreter;
  static final rec.AudioRecorder _recorder = rec.AudioRecorder();

  static String? _lastPath;
  static bool _busy = false;

  static const int _sampleRate = 16000;
  static const int _seconds = 1;
  static const int _needSamples = _sampleRate * _seconds;
  static const List<String> labels = ["Basah", "Kering", "Non"];

  static Future<void> _loadModel() async {
    if (_interpreter != null) return;
    _interpreter = await Interpreter.fromAsset(
      'assets/model/model_batuk.tflite',
      options: InterpreterOptions()..threads = 2,
    );
  }

  static Future<bool> isRecording() async {
    try {
      return await _recorder.isRecording();
    } catch (_) {
      return false;
    }
  }

  static Future<void> startRecording() async {
    if (_busy) return;
    _busy = true;

    try {
      await _loadModel();

      // Cegah start kalau sudah recording (biar gak precondition)
      if (await _recorder.isRecording()) return;

      final mic = await Permission.microphone.request();
      if (!mic.isGranted) throw Exception("Izin microphone ditolak");

      final ok = await _recorder.hasPermission();
      if (!ok) throw Exception("Recorder tidak punya permission");

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/cough_${DateTime.now().millisecondsSinceEpoch}.wav';
      _lastPath = path;

      await _recorder.start(
        rec.RecordConfig(
          encoder: rec.AudioEncoder.wav,
          sampleRate: _sampleRate,
          numChannels: 1,
          bitRate: 128000,
        ),
        path: path,
      );

      // tunggu sebentar biar state recorder bener2 siap (hindari precondition)
      await Future.delayed(const Duration(milliseconds: 120));
    } finally {
      _busy = false;
    }
  }

  static Future<Map<String, dynamic>> stopAndPredict() async {
    if (_busy) throw Exception("Sedang proses, tunggu...");
    _busy = true;

    try {
      // Cegah stop kalau belum recording (biar gak precondition)
      final recState = await _recorder.isRecording();
      if (!recState) {
        throw Exception("Belum mulai merekam");
      }

      final filePath = await _recorder.stop();

      final path = filePath ?? _lastPath;
      if (path == null) throw Exception("Gagal stop rekaman (path null)");

      final audio = await _wavToFloat(path);
      return _runTflite(audio);
    } finally {
      _busy = false;
    }
  }

  static Future<List<double>> _wavToFloat(String path) async {
    final bytes = await File(path).readAsBytes();
    if (bytes.length <= 44) throw Exception("File WAV kosong/rusak");

    final pcm = bytes.sublist(44);
    final bd = ByteData.sublistView(Uint8List.fromList(pcm));
    final samples = <double>[];

    for (int i = 0; i + 1 < bd.lengthInBytes; i += 2) {
      final v = bd.getInt16(i, Endian.little);
      samples.add(v / 32768.0);
    }

    if (samples.length > _needSamples) return samples.sublist(0, _needSamples);
    if (samples.length < _needSamples) {
      return samples + List.filled(_needSamples - samples.length, 0.0);
    }
    return samples;
  }

  static Map<String, dynamic> _runTflite(List<double> audio) {
    if (_interpreter == null) throw Exception("Model belum diload");

    final input = [audio]; // [1,16000]
    final output = List.generate(1, (_) => List.filled(labels.length, 0.0));

    _interpreter!.run(input, output);

    final scores = output[0];
    int maxIdx = 0;
    double maxVal = scores[0];

    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > maxVal) {
        maxVal = scores[i];
        maxIdx = i;
      }
    }

    return {"label": labels[maxIdx], "confidence": maxVal};
  }

  static Future<void> dispose() async {
    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (_) {}
    await _recorder.dispose();
    _interpreter?.close();
    _interpreter = null;
  }
}
