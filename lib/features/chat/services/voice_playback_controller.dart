import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;

/// Shared per chat room so playing a new voice note pauses any previous one.
class VoicePlaybackController extends ChangeNotifier {
  VoicePlaybackController({AudioPlayer? player})
    : _player = player ?? AudioPlayer() {
    _posSub = _player.onPositionChanged.listen((pos) {
      _position = pos;
      notifyListeners();
    });
    _durSub = _player.onDurationChanged.listen((dur) {
      if (dur > Duration.zero) {
        _duration = dur;
        notifyListeners();
      }
    });
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      if (state == PlayerState.playing ||
          state == PlayerState.paused ||
          state == PlayerState.completed) {
        _isBuffering = false;
      }
      notifyListeners();
    });
    _doneSub = _player.onPlayerComplete.listen((_) {
      _isPlaying = false;
      _position = Duration.zero;
      notifyListeners();
    });
  }

  final AudioPlayer _player;

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<void>? _doneSub;

  String? _activeMessageId;
  bool _isPlaying = false;
  bool _isBuffering = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  String? get activeMessageId => _activeMessageId;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  Duration get position => _position;
  Duration get duration => _duration;

  bool isActive(String messageId) => _activeMessageId == messageId;

  bool isPlayingMessage(String messageId) =>
      _activeMessageId == messageId && _isPlaying;

  bool isBufferingMessage(String messageId) =>
      _activeMessageId == messageId && _isBuffering;

  double progressFor(String messageId, {int? fallbackDurationMs}) {
    if (_activeMessageId != messageId) return 0.0;
    final totalMs = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds
        : (fallbackDurationMs ?? 0);
    if (totalMs <= 0) return 0.0;
    return (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  Duration positionFor(String messageId) =>
      _activeMessageId == messageId ? _position : Duration.zero;

  Future<void> togglePlay({
    required String messageId,
    required String url,
    int? fallbackDurationMs,
  }) async {
    if (url.trim().isEmpty) return;

    if (_activeMessageId == messageId) {
      if (_isPlaying) {
        await _player.pause();
      } else if (_position > Duration.zero &&
          (_duration == Duration.zero || _position < _duration)) {
        await _player.resume();
      } else {
        _isBuffering = true;
        notifyListeners();
        await _player.play(UrlSource(url));
      }
      return;
    }

    _activeMessageId = messageId;
    _position = Duration.zero;
    _duration = fallbackDurationMs != null && fallbackDurationMs > 0
        ? Duration(milliseconds: fallbackDurationMs)
        : Duration.zero;
    _isBuffering = true;
    notifyListeners();

    try {
      await _player.stop();
      await _player.play(UrlSource(url));
    } catch (_) {
      _isBuffering = false;
      _isPlaying = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> seek({
    required String messageId,
    required double fraction,
    int? fallbackDurationMs,
  }) async {
    if (_activeMessageId != messageId) return;
    final totalMs = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds
        : (fallbackDurationMs ?? 0);
    if (totalMs <= 0) return;

    final target = Duration(
      milliseconds: (totalMs * fraction.clamp(0.0, 1.0)).round(),
    );
    _position = target;
    notifyListeners();
    await _player.seek(target);
  }

  Future<void> stop() async {
    _activeMessageId = null;
    _isPlaying = false;
    _isBuffering = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    await _player.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _doneSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
