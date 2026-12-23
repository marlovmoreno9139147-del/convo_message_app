import 'dart:convert';
import 'dart:math';

abstract final class QrPayload {
  static const String webHost = 'convoapp.dev';
  static const String webPathPrefix = '/q/';
  static const String customScheme = 'convo';

  static final Random _random = Random.secure();
  static final RegExp _tokenPattern = RegExp(r'^[A-Za-z0-9_-]{16,128}$');

  static String generateToken({int byteLength = 24}) {
    final bytes = List<int>.generate(byteLength, (_) => _random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String encode(String token) => 'https://$webHost$webPathPrefix$token';

  /// Extracts a valid Convo QR token from a scanned payload, or returns null
  /// if the QR code does not belong to Convo.
  static String? parseToken(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (_tokenPattern.hasMatch(trimmed)) {
      return trimmed;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    // convo://q/<token>
    if (uri.scheme == customScheme && uri.host == 'q') {
      final candidate = uri.pathSegments.isNotEmpty
          ? uri.pathSegments.first
          : '';
      return _tokenPattern.hasMatch(candidate) ? candidate : null;
    }

    // https://convoapp.dev/q/<token>
    if ((uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.toLowerCase() == webHost &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments.first == 'q') {
      final candidate = uri.pathSegments[1];
      return _tokenPattern.hasMatch(candidate) ? candidate : null;
    }

    return null;
  }
}
