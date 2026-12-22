enum PrivacyAudience {
  everyone('everyone', 'Everyone', 'Anyone on Convo'),
  friends('friends', 'Friends only', 'Only people you have added as friends'),
  onlyMe('onlyMe', 'Only me', 'Visible only to you');

  const PrivacyAudience(this.value, this.label, this.description);

  final String value;
  final String label;
  final String description;

  static PrivacyAudience fromValue(
    Object? raw, {
    required PrivacyAudience fallback,
  }) {
    if (raw is String) {
      for (final option in PrivacyAudience.values) {
        if (option.value == raw) return option;
      }
    }
    return fallback;
  }
}

class PrivacySettings {
  const PrivacySettings({
    this.showOnlineStatus = true,
    this.readReceipts = true,
    this.discoverableInSearch = true,
    this.allowQrDiscovery = true,
    this.messageAudience = PrivacyAudience.everyone,
    this.storyAudience = PrivacyAudience.friends,
    this.photoAudience = PrivacyAudience.everyone,
    this.groupInviteAudience = PrivacyAudience.friends,
  });

  final bool showOnlineStatus;
  final bool readReceipts;
  final bool discoverableInSearch;
  final bool allowQrDiscovery;
  final PrivacyAudience messageAudience;
  final PrivacyAudience storyAudience;
  final PrivacyAudience photoAudience;
  final PrivacyAudience groupInviteAudience;

  factory PrivacySettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const PrivacySettings();
    return PrivacySettings(
      showOnlineStatus: (map['showOnlineStatus'] as bool?) ?? true,
      readReceipts: (map['readReceipts'] as bool?) ?? true,
      discoverableInSearch: (map['discoverableInSearch'] as bool?) ?? true,
      allowQrDiscovery: (map['allowQrDiscovery'] as bool?) ?? true,
      messageAudience: PrivacyAudience.fromValue(
        map['messageAudience'],
        fallback: PrivacyAudience.everyone,
      ),
      storyAudience: PrivacyAudience.fromValue(
        map['storyAudience'],
        fallback: PrivacyAudience.friends,
      ),
      photoAudience: PrivacyAudience.fromValue(
        map['photoAudience'],
        fallback: PrivacyAudience.everyone,
      ),
      groupInviteAudience: PrivacyAudience.fromValue(
        map['groupInviteAudience'],
        fallback: PrivacyAudience.friends,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
    'showOnlineStatus': showOnlineStatus,
    'readReceipts': readReceipts,
    'discoverableInSearch': discoverableInSearch,
    'allowQrDiscovery': allowQrDiscovery,
    'messageAudience': messageAudience.value,
    'storyAudience': storyAudience.value,
    'photoAudience': photoAudience.value,
    'groupInviteAudience': groupInviteAudience.value,
  };

  PrivacySettings copyWith({
    bool? showOnlineStatus,
    bool? readReceipts,
    bool? discoverableInSearch,
    bool? allowQrDiscovery,
    PrivacyAudience? messageAudience,
    PrivacyAudience? storyAudience,
    PrivacyAudience? photoAudience,
    PrivacyAudience? groupInviteAudience,
  }) {
    return PrivacySettings(
      showOnlineStatus: showOnlineStatus ?? this.showOnlineStatus,
      readReceipts: readReceipts ?? this.readReceipts,
      discoverableInSearch: discoverableInSearch ?? this.discoverableInSearch,
      allowQrDiscovery: allowQrDiscovery ?? this.allowQrDiscovery,
      messageAudience: messageAudience ?? this.messageAudience,
      storyAudience: storyAudience ?? this.storyAudience,
      photoAudience: photoAudience ?? this.photoAudience,
      groupInviteAudience: groupInviteAudience ?? this.groupInviteAudience,
    );
  }
}
