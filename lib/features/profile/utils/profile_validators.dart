import 'dart:math';

abstract final class ProfileValidators {
  static const int minDisplayNameLength = 2;
  static const int maxDisplayNameLength = 40;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 20;
  static const int maxBioLength = 160;

  static final RegExp _usernamePattern = RegExp(
    r'^[a-z0-9](?:[a-z0-9_.]*[a-z0-9])?$',
  );

  static String normalizeUsername(String raw) {
    var value = raw.trim().toLowerCase();
    if (value.startsWith('@')) {
      value = value.substring(1);
    }
    return value;
  }

  static String? validateDisplayName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter your name.';
    if (text.length < minDisplayNameLength) {
      return 'Name must be at least $minDisplayNameLength characters.';
    }
    if (text.length > maxDisplayNameLength) {
      return 'Name must be $maxDisplayNameLength characters or fewer.';
    }
    return null;
  }

  static String? validateUsername(String? value) {
    final text = normalizeUsername(value ?? '');
    if (text.isEmpty) return 'Please enter a username.';
    if (text.length < minUsernameLength) {
      return 'Username must be at least $minUsernameLength characters.';
    }
    if (text.length > maxUsernameLength) {
      return 'Username must be $maxUsernameLength characters or fewer.';
    }
    if (text.contains('..')) {
      return 'Username cannot contain consecutive dots.';
    }
    if (!_usernamePattern.hasMatch(text)) {
      return 'Use lowercase letters, numbers, dots, or underscores only.';
    }
    return null;
  }

  static String? validateBio(String? value) {
    final text = value?.trim() ?? '';
    if (text.length > maxBioLength) {
      return 'Bio must be $maxBioLength characters or fewer.';
    }
    return null;
  }

  /// Derives a rule-compliant starting username from Auth display name or email.
  static String buildInitialUsername({
    String? displayName,
    String? email,
    bool addRandomSuffix = false,
  }) {
    final rawSource = (email != null && email.contains('@'))
        ? email.split('@').first
        : (displayName ?? 'user');

    var base = rawSource
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_.]'), '')
        .replaceAll(RegExp(r'\.{2,}'), '.')
        .replaceAll(RegExp(r'^[.]+|[.]+$'), '');

    if (base.isEmpty) base = 'user';
    if (base.length < minUsernameLength) {
      base = '${base}_user';
    }

    final maxBaseLength = addRandomSuffix ? 15 : maxUsernameLength;
    if (base.length > maxBaseLength) {
      base = base.substring(0, maxBaseLength);
    }
    base = base.replaceAll(RegExp(r'[.]+$'), '');
    if (base.length < minUsernameLength) base = 'user';

    if (!addRandomSuffix) return base;

    final suffix = 1000 + Random.secure().nextInt(9000);
    return '$base$suffix';
  }
}
