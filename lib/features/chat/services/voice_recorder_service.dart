import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, VoidCallback, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import 'chat_service.dart';

class RecordedVoiceNote {
  const RecordedVoiceNote({
    required this.bytes,
    required this.durationMs,
    required this.waveform,
    this.tempPath,
    this.extension = 'm4a',
    this.mimeType = 'audio/mp4',
  });

  final Uint8List bytes;
  final int durationMs;
  final List<double> waveform;
  final String? tempPath;
  final String extension;
  final String mimeType;
}

class VoicePermissionException implements Exception {
  const VoicePermissionException(
    this.message, {
    required this.permanentlyDenied,
  });

  final String message;
  final bool permanentlyDenied;

  @override
  String toString() => message;
}

/// Written against the `record` AudioRecorder API (v5/v6).
class VoiceRecorderService extends ChangeNotifier {
  VoiceRecorderService({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  static const int _sampleIntervalMs = 120;
  static const int _minDurationMs = 600;
  static const int _maxLiveBars = 36;

  Timer? _ticker;
  DateTime? _startedAt;
  String? _activePath;
  bool _isRecording = false;
  bool _isSampling = false;
  Duration _elapsed = Duration.zero;
  final List<double> _samples = <double>[];

  bool get isRecording => _isRecording;
  Duration get elapsed => _elapsed;

  /// Latest amplitude bars for the live waveform indicator.
  List<double> get liveAmplitudes {
    if (_samples.length <= _maxLiveBars) {
      return List<double>.unmodifiable(_samples);
    }
    return List<double>.unmodifiable(
      _samples.sublist(_samples.length - _maxLiveBars),
    );
  }

  /// Starts recording an AAC-LC voice note. Throws [VoicePermissionException]
  /// when microphone access is denied or permanently denied.
  Future<void> start({VoidCallback? onMaxDurationReached}) async {
    if (_isRecording) return;

    await _ensureMicrophonePermission();

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = kIsWeb
        ? 'voice_$timestamp.m4a'
        : '${(await getTemporaryDirectory()).path}/convo_voice_$timestamp.m4a';

    _samples.clear();
    _elapsed = Duration.zero;
    _activePath = path;

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 44100,
      ),
      path: path,
    );

    _startedAt = DateTime.now();
    _isRecording = true;
    notifyListeners();

    _ticker = Timer.periodic(const Duration(milliseconds: _sampleIntervalMs), (
      _,
    ) async {
      if (!_isRecording || _isSampling) return;
      _isSampling = true;
      try {
        _elapsed = DateTime.now().difference(_startedAt ?? DateTime.now());
        if (_elapsed.inMilliseconds >= ChatService.maxVoiceDurationMs) {
          onMaxDurationReached?.call();
          return;
        }
        final amp = await _recorder.getAmplitude();
        // Convert dBFS (-50..0 typical speech floor) into 0.08..1.0 bars.
        final normalized = ((amp.current + 50.0) / 50.0).clamp(0.08, 1.0);
        _samples.add(normalized);
        notifyListeners();
      } catch (_) {
        // Ignore transient amplitude read glitches while recording.
      } finally {
        _isSampling = false;
      }
    });
  }

  /// Stops recording and returns the captured bytes + metadata.
  /// Returns `null` if the recording was too short (< 0.6s).
  Future<RecordedVoiceNote?> stop() async {
    if (!_isRecording) return null;

    _stopTicker();
    final durationMs = DateTime.now()
        .difference(_startedAt ?? DateTime.now())
        .inMilliseconds;
    final capturedSamples = List<double>.from(_samples);
    final fallbackPath = _activePath;

    _isRecording = false;
    _startedAt = null;
    _elapsed = Duration.zero;
    _samples.clear();
    _activePath = null;
    notifyListeners();

    final outputPath = await _recorder.stop() ?? fallbackPath;
    if (outputPath == null || durationMs < _minDurationMs) {
      await deleteTempFile(outputPath);
      return null;
    }

    final bytes = await _readRecordedBytes(outputPath);
    if (bytes.isEmpty) {
      await deleteTempFile(outputPath);
      throw const ChatFailure('Voice recording is empty.');
    }

    return RecordedVoiceNote(
      bytes: bytes,
      durationMs: durationMs,
      waveform: capturedSamples,
      tempPath: outputPath,
      extension: 'm4a',
      mimeType: 'audio/mp4',
    );
  }

  /// Cancels the active recording and removes the temporary file.
  Future<void> cancel() async {
    if (!_isRecording) return;

    _stopTicker();
    final path = _activePath;
    _isRecording = false;
    _startedAt = null;
    _elapsed = Duration.zero;
    _samples.clear();
    _activePath = null;
    notifyListeners();

    try {
      await _recorder.cancel();
    } catch (_) {
      // Recorder may already be stopped.
    }
    await deleteTempFile(path);
  }

  Future<void> deleteTempFile(String? path) async {
    if (kIsWeb || path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort temp cleanup.
    }
  }

  Future<Uint8List> _readRecordedBytes(String path) async {
    if (kIsWeb) {
      final response = await http.get(Uri.parse(path));
      return response.bodyBytes;
    }
    return File(path).readAsBytes();
  }

  Future<void> _ensureMicrophonePermission() async {
    if (kIsWeb) {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        throw const VoicePermissionException(
          'Microphone access is blocked. Allow it in your browser settings.',
          permanentlyDenied: true,
        );
      }
      return;
    }

    var status = await Permission.microphone.status;
    if (status.isGranted) return;

    status = await Permission.microphone.request();
    if (status.isGranted) return;

    if (status.isPermanentlyDenied || status.isRestricted) {
      throw const VoicePermissionException(
        'Microphone permission is disabled. Enable it in Settings to record voice notes.',
        permanentlyDenied: true,
      );
    }

    throw const VoicePermissionException(
      'Microphone permission is needed to record voice messages.',
      permanentlyDenied: false,
    );
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stopTicker();
    _recorder.dispose();
    super.dispose();
  }
}
