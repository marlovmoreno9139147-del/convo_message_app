String formatRelativeTime(DateTime? dateTime, {bool longPrefix = false}) {
  if (dateTime == null) return longPrefix ? 'Requested: just now' : 'Just now';

  final diff = DateTime.now().difference(dateTime);
  String value;

  if (diff.inSeconds < 60) {
    value = 'just now';
  } else if (diff.inMinutes < 60) {
    value = '${diff.inMinutes}m ago';
  } else if (diff.inHours < 24) {
    value = '${diff.inHours}h ago';
  } else if (diff.inDays < 7) {
    value = '${diff.inDays}d ago';
  } else {
    value = '${(diff.inDays / 7).floor()}w ago';
  }

  if (!longPrefix) {
    return value == 'just now' ? 'Just now' : value;
  }
  return 'Requested: $value';
}

String firstNameOf(String displayName) {
  final trimmed = displayName.trim();
  if (trimmed.isEmpty) return 'Friend';
  return trimmed.split(RegExp(r'\s+')).first;
}

String formatStoryExpiry(DateTime? expiresAt) {
  if (expiresAt == null) return 'Expires in 24h';
  final remaining = expiresAt.difference(DateTime.now());
  if (remaining.isNegative || remaining.inSeconds <= 0) return 'Expired';
  if (remaining.inHours >= 1) return 'Expires in ${remaining.inHours}h';
  if (remaining.inMinutes >= 1) return 'Expires in ${remaining.inMinutes}m';
  return 'Expiring soon';
}
