/// Users whose `lastSeen` timestamp is older than this threshold are no longer
/// displayed with the green active indicator dot.
const Duration kActiveOnlineThreshold = Duration(minutes: 1);

/// Returns `true` only when the user has online status enabled, is marked
/// online, and was active within [kActiveOnlineThreshold] (1 minute).
bool isUserEffectivelyOnline({
  required bool isOnline,
  required bool showOnlineStatus,
  required DateTime? lastSeen,
  DateTime? now,
}) {
  if (!isOnline || !showOnlineStatus || lastSeen == null) {
    return false;
  }

  final diff = (now ?? DateTime.now()).difference(lastSeen);
  // Treat slight clock skew (negative diff) as active now.
  if (diff.isNegative) return true;
  return diff <= kActiveOnlineThreshold;
}

/// Formats a user's presence subtitle for chat headers, info screens, and lists.
///
/// Examples:
/// - `'Active now'`
/// - `'Active 2m ago'`
/// - `'Active 3h ago'`
/// - `'Active 4d ago'`
/// - `'Active 2w ago'`
String formatActiveStatus({
  required bool isOnline,
  required bool showOnlineStatus,
  required DateTime? lastSeen,
  String fallback = 'Convo user',
  DateTime? now,
}) {
  if (!showOnlineStatus) return fallback;

  final reference = now ?? DateTime.now();
  if (isUserEffectivelyOnline(
    isOnline: isOnline,
    showOnlineStatus: showOnlineStatus,
    lastSeen: lastSeen,
    now: reference,
  )) {
    return 'Active now';
  }

  if (lastSeen == null) return fallback;

  final diff = reference.difference(lastSeen);
  if (diff.isNegative) return 'Active now';

  if (diff.inMinutes < 60) {
    final minutes = diff.inMinutes < 1 ? 1 : diff.inMinutes;
    return 'Active ${minutes}m ago';
  }
  if (diff.inHours < 24) {
    return 'Active ${diff.inHours}h ago';
  }
  if (diff.inDays < 7) {
    return 'Active ${diff.inDays}d ago';
  }
  return 'Active ${(diff.inDays / 7).floor()}w ago';
}
