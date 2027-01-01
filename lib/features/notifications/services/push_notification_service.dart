import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart'
    hide NotificationSettings;
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../firebase_options.dart';
import '../../chat/screens/chat_room_screen.dart';
import '../../chat/screens/group_chat_room_screen.dart';
import '../../chat/services/chat_service.dart';
import '../../friends/models/story_item.dart';
import '../../friends/screens/story_viewer_screen.dart';
import '../../friends/services/friends_service.dart';
import '../../profile/models/notification_settings.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/services/profile_service.dart';
import '../models/notification_item.dart';
import 'notifications_service.dart';

const String _kDefaultChannelId = 'convo_notifications';
const String _kDefaultChannelName = 'Convo Notifications';
const String _kDefaultChannelDesc =
    'Messages, friend requests, and story alerts from Convo.';

const String _kSilentChannelId = 'convo_notifications_silent';
const String _kSilentChannelName = 'Convo Silent Notifications';
const String _kSilentChannelDesc =
    'Muted Convo alerts without sound or vibration.';

const String _kAndroidIcon = '@mipmap/ic_launcher';

/// Top-level background message handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  // OS automatically displays messages containing a `notification` block
  // while the app is backgrounded or terminated. Show a local alert for
  // data-only FCM messages so nothing is silently dropped.
  if (!kIsWeb && message.notification == null && message.data.isNotEmpty) {
    final title = (message.data['title'] as String?)?.trim();
    final body = (message.data['body'] as String?)?.trim();
    await PushNotificationService.showBackgroundDataNotification(
      id: message.messageId?.hashCode ?? message.hashCode,
      title: (title != null && title.isNotEmpty) ? title : 'Convo',
      body: (body != null && body.isNotEmpty)
          ? body
          : 'You have a new notification.',
      payload: jsonEncode(message.data),
    );
  }
}

/// Manages Firebase Cloud Messaging (FCM) tokens, permissions, foreground and
/// background device notifications, and tap-to-navigate routing.
class PushNotificationService with WidgetsBindingObserver {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static const String _seenIdsPrefix = 'convo_seen_push_ids_';
  static const int _maxStoredSeenIds = 300;
  static const Duration _seedSettleWindow = Duration(seconds: 3);
  static bool _backgroundHandlerRegistered = false;

  /// Passed to [MaterialApp.navigatorKey] so notification taps can navigate.
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _hasSeededFeed = false;
  bool _isForeground = true;
  DateTime? _feedStartedAt;
  String? _activeUid;
  String? _activeChatId;
  String? _lastKnownToken;
  NotificationSettings _settings = const NotificationSettings();

  final Set<String> _seenNotificationIds = <String>{};
  final Map<String, StoryItem> _storyCache = <String, StoryItem>{};
  Timer? _persistSeenTimer;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserProfile?>? _profileSub;
  StreamSubscription<List<AppNotification>>? _feedSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  static void registerBackgroundHandler() {
    if (_backgroundHandlerRegistered) return;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    _backgroundHandlerRegistered = true;
  }

  bool get _supportsLocalNotifications =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// Initializes FCM + local device notifications. Safe to call multiple times.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    final initialState = WidgetsBinding.instance.lifecycleState;
    _isForeground =
        initialState == null || initialState == AppLifecycleState.resumed;

    registerBackgroundHandler();

    if (_supportsLocalNotifications) {
      await _initLocalNotifications();
    }

    await _initFirebaseMessaging();

    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      await _onAuthChanged(currentUser);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
  }

  bool _shouldSuppressChat(String? chatId) {
    return _isForeground &&
        chatId != null &&
        chatId.isNotEmpty &&
        chatId == _activeChatId;
  }

  /// Marks a chat as currently visible so incoming alerts for that chat do not
  /// buzz the device while the user is already reading it.
  void setActiveChatId(String? chatId) {
    final normalized = chatId?.trim();
    _activeChatId = (normalized != null && normalized.isNotEmpty)
        ? normalized
        : null;
  }

  /// Clears the active chat only if it matches [chatId] (prevents race issues
  /// when switching quickly between rooms).
  void clearActiveChatId(String chatId) {
    if (_activeChatId == chatId.trim()) {
      _activeChatId = null;
    }
  }

  /// Displays a local notification from a background data-only FCM isolate.
  static Future<void> showBackgroundDataNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    final plugin = FlutterLocalNotificationsPlugin();
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings(_kAndroidIcon),
      iOS: DarwinInitializationSettings(),
    );
    await plugin.initialize(settings: initSettings);

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _kDefaultChannelId,
        _kDefaultChannelName,
        channelDescription: _kDefaultChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: _kAndroidIcon,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings(_kAndroidIcon);
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    try {
      await _localNotifications.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _onLocalNotificationTapped,
      );

      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true &&
          launchDetails?.notificationResponse != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _onLocalNotificationTapped(launchDetails!.notificationResponse!);
        });
      }

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _kDefaultChannelId,
            _kDefaultChannelName,
            description: _kDefaultChannelDesc,
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _kSilentChannelId,
            _kSilentChannelName,
            description: _kSilentChannelDesc,
            importance: Importance.low,
            playSound: false,
            enableVibration: false,
          ),
        );
        await androidPlugin.requestNotificationsPermission();
      }
    } catch (e) {
      debugPrint('Local notifications initialization skipped: $e');
    }
  }

  Future<void> _initFirebaseMessaging() async {
    final messaging = FirebaseMessaging.instance;

    try {
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS)) {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }
    } catch (e) {
      debugPrint('FCM permission request skipped: $e');
    }

    _onMessageSub?.cancel();
    _onMessageSub = FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    _onMessageOpenedSub?.cancel();
    _onMessageOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _handleNavigationData(message.data),
    );

    _onTokenRefreshSub?.cancel();
    // The app stores FCM registration tokens for its notification sender;
    // installation IDs from register() are not interchangeable with them.
    // ignore: deprecated_member_use
    _onTokenRefreshSub = messaging.onTokenRefresh.listen(
      (newToken) {
        _lastKnownToken = newToken;
        final uid = _activeUid;
        if (uid != null && newToken.trim().isNotEmpty) {
          _saveToken(uid, newToken);
        }
      },
      onError: (Object error) {
        debugPrint('FCM token refresh failed: $error');
      },
    );

    try {
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleNavigationData(initialMessage.data);
        });
      }
    } catch (e) {
      debugPrint('FCM getInitialMessage skipped: $e');
    }
  }

  Future<void> _onAuthChanged(User? user) async {
    final previousUid = _activeUid;
    final nextUid = user?.uid;

    if (previousUid == nextUid) return;

    if (previousUid != null) {
      await _cleanupForSignOut(previousUid);
    }

    _cancelUserSubscriptions();
    _persistSeenTimer?.cancel();
    _persistSeenTimer = null;
    _seenNotificationIds.clear();
    _storyCache.clear();
    _hasSeededFeed = false;
    _feedStartedAt = null;
    _activeUid = nextUid;
    _settings = const NotificationSettings();

    if (nextUid == null) return;

    await _loadSeenIds(nextUid);
    await _syncCurrentToken(nextUid);

    _profileSub = ProfileService()
        .streamProfile(nextUid)
        .listen(
          (profile) {
            if (profile != null) {
              _settings = profile.notifications;
            }
          },
          onError: (Object e) {
            debugPrint('Notification settings stream error: $e');
          },
        );

    _feedStartedAt = DateTime.now();
    _feedSub = NotificationsService().streamNotifications().listen(
      (items) => _onFeedUpdated(nextUid, items),
      onError: (Object e) {
        debugPrint('Live notification feed error: $e');
      },
    );
  }

  Future<void> _loadSeenIds(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('$_seenIdsPrefix$uid');
      if (saved != null && saved.isNotEmpty) {
        _seenNotificationIds.addAll(saved);
        _hasSeededFeed = true;
      }
    } catch (_) {
      // Safe fallback to in-memory seeding.
    }
  }

  void _schedulePersistSeenIds(String uid) {
    _persistSeenTimer?.cancel();
    _persistSeenTimer = Timer(const Duration(milliseconds: 400), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final list = _seenNotificationIds.toList();
        final trimmed = list.length > _maxStoredSeenIds
            ? list.sublist(list.length - _maxStoredSeenIds)
            : list;
        await prefs.setStringList('$_seenIdsPrefix$uid', trimmed);
      } catch (_) {
        // Ignore transient SharedPreferences write errors.
      }
    });
  }

  Future<void> _syncCurrentToken(String uid) async {
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.trim().isEmpty) return;
      _lastKnownToken = token;
      await _saveToken(uid, token);
    } catch (e) {
      debugPrint('Could not retrieve FCM token: $e');
    }
  }

  Future<void> _saveToken(String uid, String token) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'fcmUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Could not persist FCM token: $e');
    }
  }

  Future<void> _cleanupForSignOut(String uid) async {
    final token = _lastKnownToken;
    if (token == null || token.trim().isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'fcmTokens': FieldValue.arrayRemove([token]),
      });
    } catch (_) {
      // Ignore if signed out before Firestore write completes.
    }
  }

  void _cancelUserSubscriptions() {
    _profileSub?.cancel();
    _profileSub = null;
    _feedSub?.cancel();
    _feedSub = null;
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    if (!_settings.enabled) return;

    final data = message.data;
    final chatId = (data['chatId'] as String?)?.trim();
    if (_shouldSuppressChat(chatId)) {
      return;
    }

    if (!_shouldShowForRemoteData(data)) return;

    final rawTitle =
        message.notification?.title ?? (data['title'] as String?)?.trim();
    final rawBody =
        message.notification?.body ?? (data['body'] as String?)?.trim();

    final title = _settings.showPreviews
        ? ((rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : 'Convo')
        : 'Convo';
    final body = _settings.showPreviews
        ? (rawBody ?? 'You have a new notification.')
        : 'New notification';

    await _showDeviceNotification(
      id: message.messageId?.hashCode ?? message.hashCode,
      title: title,
      body: body,
      payload: data.isNotEmpty ? jsonEncode(data) : null,
    );
  }

  void _onFeedUpdated(String uid, List<AppNotification> items) {
    // Wait until Firestore returns initial data (or the settle window passes)
    // before marking the feed as seeded so the initial empty microtask emission
    // does not cause existing unread alerts to replay on app startup.
    if (!_hasSeededFeed) {
      final elapsed = _feedStartedAt != null
          ? DateTime.now().difference(_feedStartedAt!)
          : Duration.zero;
      if (items.isEmpty && elapsed < _seedSettleWindow) {
        return;
      }
      _hasSeededFeed = true;
      for (final item in items) {
        _seenNotificationIds.add(item.id);
        if (item.storyItem != null) {
          _storyCache[item.storyItem!.id] = item.storyItem!;
        }
      }
      _schedulePersistSeenIds(uid);
      return;
    }

    bool addedSeen = false;
    for (final item in items) {
      if (item.storyItem != null) {
        _storyCache[item.storyItem!.id] = item.storyItem!;
      }

      final isNew = _seenNotificationIds.add(item.id);
      if (!isNew) continue;
      addedSeen = true;
      if (item.isRead) continue;
      if (!_settings.enabled) continue;
      if (item.actorUid == uid) continue;
      if (_shouldSuppressChat(item.chatId)) continue;
      if (!_shouldShowForAppNotification(item)) continue;

      final title = _settings.showPreviews ? item.actorName : 'Convo';
      final body = _settings.showPreviews
          ? _composeNotificationBody(item)
          : _genericBodyForType(item.type);

      final payload = <String, dynamic>{
        'notificationId': item.id,
        'type': item.type.name,
        if (item.chatId != null) 'chatId': item.chatId,
        if (item.actorUid != null) 'peerUid': item.actorUid,
        if (item.chatThread?.isGroup == true) 'isGroup': 'true',
        if (item.storyId != null) 'storyId': item.storyId,
      };

      unawaited(
        _showDeviceNotification(
          id: item.id.hashCode & 0x7fffffff,
          title: title,
          body: body,
          payload: jsonEncode(payload),
        ),
      );
    }

    if (addedSeen) {
      _schedulePersistSeenIds(uid);
    }
  }

  String _composeNotificationBody(AppNotification item) {
    final target = (item.targetName != null && item.targetName!.isNotEmpty)
        ? ' ${item.targetName}'
        : '';
    final actionLine = '${item.actionText}$target'.trim();
    final preview = item.previewText?.trim();
    if (preview != null && preview.isNotEmpty) {
      return '$actionLine: $preview';
    }
    return actionLine;
  }

  String _genericBodyForType(NotificationType type) {
    return switch (type) {
      NotificationType.friendRequest => 'You have a new friend request',
      NotificationType.friendAccepted => 'A friend request was accepted',
      NotificationType.storyPost ||
      NotificationType.reaction => 'New story activity',
      NotificationType.groupInvite => 'You were invited to a group chat',
      NotificationType.securityAlert => 'Security alert',
      _ => 'You have a new message',
    };
  }

  bool _shouldShowForAppNotification(AppNotification item) {
    final isGroup = item.chatThread?.isGroup == true;
    return switch (item.type) {
      NotificationType.unreadReminder ||
      NotificationType.mention ||
      NotificationType.messageRequest =>
        isGroup ? _settings.groupMessages : _settings.messages,
      NotificationType.groupInvite => _settings.groupMessages,
      NotificationType.friendRequest ||
      NotificationType.friendAccepted => _settings.friendRequests,
      NotificationType.storyPost ||
      NotificationType.reaction => _settings.stories,
      NotificationType.birthdayReminder ||
      NotificationType.securityAlert => true,
    };
  }

  bool _shouldShowForRemoteData(Map<String, dynamic> data) {
    final typeRaw = (data['type'] as String?)?.trim();
    if (typeRaw == null || typeRaw.isEmpty) return true;
    final isGroup =
        data['isGroup'] == true || data['isGroup']?.toString() == 'true';
    final type = NotificationType.fromValue(typeRaw);
    return switch (type) {
      NotificationType.unreadReminder ||
      NotificationType.mention ||
      NotificationType.messageRequest =>
        isGroup ? _settings.groupMessages : _settings.messages,
      NotificationType.groupInvite => _settings.groupMessages,
      NotificationType.friendRequest ||
      NotificationType.friendAccepted => _settings.friendRequests,
      NotificationType.storyPost ||
      NotificationType.reaction => _settings.stories,
      NotificationType.birthdayReminder ||
      NotificationType.securityAlert => true,
    };
  }

  Future<void> _showDeviceNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_supportsLocalNotifications) return;

    final useSilent = !_settings.sound && !_settings.vibration;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        useSilent ? _kSilentChannelId : _kDefaultChannelId,
        useSilent ? _kSilentChannelName : _kDefaultChannelName,
        channelDescription: useSilent
            ? _kSilentChannelDesc
            : _kDefaultChannelDesc,
        importance: useSilent ? Importance.low : Importance.high,
        priority: useSilent ? Priority.low : Priority.high,
        playSound: _settings.sound,
        enableVibration: _settings.vibration,
        icon: _kAndroidIcon,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: _settings.sound,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: _settings.sound,
      ),
    );

    try {
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Could not display device notification: $e');
    }
  }

  void _onLocalNotificationTapped(NotificationResponse response) {
    final rawPayload = response.payload;
    if (rawPayload == null || rawPayload.trim().isEmpty) return;

    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is Map<String, dynamic>) {
        unawaited(_handleNavigationData(decoded));
      } else if (decoded is Map) {
        unawaited(
          _handleNavigationData(
            decoded.map((k, v) => MapEntry(k.toString(), v)),
          ),
        );
      }
    } catch (e) {
      debugPrint('Invalid notification payload: $e');
    }
  }

  Future<void> _handleNavigationData(Map<String, dynamic> data) async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    final chatId = (data['chatId'] as String?)?.trim();
    final isGroup =
        data['isGroup'] == true || data['isGroup']?.toString() == 'true';
    final peerUid = (data['peerUid'] as String?)?.trim();
    final storyId = (data['storyId'] as String?)?.trim();

    if (chatId != null && chatId.isNotEmpty) {
      if (isGroup) {
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => GroupChatRoomScreen(chatId: chatId),
          ),
        );
        return;
      }

      if (peerUid != null && peerUid.isNotEmpty) {
        final peer = await ChatService().fetchUserProfile(peerUid);
        if (peer != null && navigatorKey.currentState != null) {
          navigatorKey.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) => ChatRoomScreen(peer: peer, initialChatId: chatId),
            ),
          );
          return;
        }
      }
    }

    if (storyId != null && storyId.isNotEmpty) {
      final cachedStory = _storyCache[storyId];
      if (cachedStory != null) {
        final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
        final group = StoryGroup(
          authorUid: cachedStory.authorUid,
          authorName: cachedStory.authorName,
          authorPhotoUrl: cachedStory.authorPhotoUrl,
          stories: [cachedStory],
          isMine: cachedStory.authorUid == currentUid,
          hasUnseen: !cachedStory.isViewedBy(currentUid),
        );
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => StoryViewerScreen(
              group: group,
              friendsService: FriendsService(),
            ),
          ),
        );
      }
    }
  }

  void dispose() {
    if (_initialized) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _persistSeenTimer?.cancel();
    _authSub?.cancel();
    _onMessageSub?.cancel();
    _onMessageOpenedSub?.cancel();
    _onTokenRefreshSub?.cancel();
    _cancelUserSubscriptions();
  }
}
