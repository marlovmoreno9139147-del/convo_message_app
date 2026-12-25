import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

/// Keeps the signed-in user's `isOnline` and `lastSeen` fields fresh while the
/// app is active in the foreground so the 1-minute active indicator stays
/// accurate.
class PresenceService with WidgetsBindingObserver {
  PresenceService._();

  static final PresenceService instance = PresenceService._();

  static const Duration _heartbeatInterval = Duration(seconds: 30);

  StreamSubscription<User?>? _authSub;
  Timer? _heartbeatTimer;
  bool _started = false;
  bool _isForeground = true;
  String? _activeUid;

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);

    final initialState = WidgetsBinding.instance.lifecycleState;
    _isForeground =
        initialState == null || initialState == AppLifecycleState.resumed;

    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      final previousUid = _activeUid;
      _activeUid = user?.uid;

      if (user == null) {
        _stopHeartbeat();
        if (previousUid != null) {
          _writePresence(previousUid, isOnline: false);
        }
        return;
      }

      if (_isForeground) {
        _startHeartbeat(user.uid);
      }
    });
  }

  void stop() {
    if (!_started) return;
    _started = false;
    WidgetsBinding.instance.removeObserver(this);
    _authSub?.cancel();
    _authSub = null;
    _stopHeartbeat();
    final uid = _activeUid;
    _activeUid = null;
    if (uid != null) {
      _writePresence(uid, isOnline: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final uid = _activeUid;
    if (state == AppLifecycleState.resumed) {
      _isForeground = true;
      if (uid != null) {
        _startHeartbeat(uid);
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _isForeground = false;
      _stopHeartbeat();
      if (uid != null) {
        _writePresence(uid, isOnline: false);
      }
    }
  }

  void _startHeartbeat(String uid) {
    _stopHeartbeat();
    _writePresence(uid, isOnline: true);
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (_isForeground && _activeUid == uid) {
        _writePresence(uid, isOnline: true);
      }
    });
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  Future<void> _writePresence(String uid, {required bool isOnline}) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Ignore transient offline/sign-out write failures.
    }
  }
}
