class NotificationSettings {
  const NotificationSettings({
    this.enabled = true,
    this.messages = true,
    this.groupMessages = true,
    this.friendRequests = true,
    this.stories = true,
    this.showPreviews = true,
    this.sound = true,
    this.vibration = true,
  });

  final bool enabled;
  final bool messages;
  final bool groupMessages;
  final bool friendRequests;
  final bool stories;
  final bool showPreviews;
  final bool sound;
  final bool vibration;

  factory NotificationSettings.fromMap(Object? raw) {
    if (raw is! Map) return const NotificationSettings();

    return NotificationSettings(
      enabled: _readBool(raw, 'enabled', fallback: true),
      messages: _readBool(raw, 'messages', fallback: true),
      groupMessages: _readBool(raw, 'groupMessages', fallback: true),
      friendRequests: _readBool(raw, 'friendRequests', fallback: true),
      stories: _readBool(raw, 'stories', fallback: true),
      showPreviews: _readBool(raw, 'showPreviews', fallback: true),
      sound: _readBool(raw, 'sound', fallback: true),
      vibration: _readBool(raw, 'vibration', fallback: true),
    );
  }

  Map<String, bool> toMap() => {
    'enabled': enabled,
    'messages': messages,
    'groupMessages': groupMessages,
    'friendRequests': friendRequests,
    'stories': stories,
    'showPreviews': showPreviews,
    'sound': sound,
    'vibration': vibration,
  };

  NotificationSettings copyWith({
    bool? enabled,
    bool? messages,
    bool? groupMessages,
    bool? friendRequests,
    bool? stories,
    bool? showPreviews,
    bool? sound,
    bool? vibration,
  }) {
    return NotificationSettings(
      enabled: enabled ?? this.enabled,
      messages: messages ?? this.messages,
      groupMessages: groupMessages ?? this.groupMessages,
      friendRequests: friendRequests ?? this.friendRequests,
      stories: stories ?? this.stories,
      showPreviews: showPreviews ?? this.showPreviews,
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration,
    );
  }

  static bool _readBool(
    Map<dynamic, dynamic> map,
    String key, {
    required bool fallback,
  }) {
    final value = map[key];
    return value is bool ? value : fallback;
  }
}
