class UrlUtils {
  UrlUtils._();

  static final RegExp _urlRegex = RegExp(
    r'''(?<![@\w])((?:https?:\/\/|www\.)[^\s<>"{}|\\^`\[\]]+)''',
    caseSensitive: false,
  );

  /// Returns all normalized `http`/`https` URLs found in [text].
  static List<String> extractAllUrls(String text) {
    final results = <String>[];
    for (final match in _urlRegex.allMatches(text)) {
      final raw = _trimTrailingPunctuation(match.group(1) ?? '');
      final uri = normalizeHttpUri(raw);
      if (uri != null) {
        results.add(uri.toString());
      }
    }
    return results;
  }

  /// Returns the first valid `http`/`https` URL in [text], or null.
  static String? extractFirstUrl(String text) {
    final urls = extractAllUrls(text);
    return urls.isEmpty ? null : urls.first;
  }

  /// Parses [raw] and returns a [Uri] only if it is a valid `http`/`https` URL.
  static Uri? normalizeHttpUri(String raw) {
    var candidate = raw.trim();
    if (candidate.isEmpty) return null;

    if (candidate.toLowerCase().startsWith('www.')) {
      candidate = 'https://$candidate';
    }

    final uri = Uri.tryParse(candidate);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (!uri.host.contains('.')) return null;

    return uri;
  }

  /// Returns the lowercase hostname without a leading `www.`.
  static String displayDomain(String raw) {
    final uri = normalizeHttpUri(raw);
    if (uri == null) return '';
    return uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  }

  static String _trimTrailingPunctuation(String input) {
    var value = input;
    while (value.isNotEmpty) {
      final last = value[value.length - 1];
      if (last == '.' ||
          last == ',' ||
          last == '!' ||
          last == '?' ||
          last == ';') {
        value = value.substring(0, value.length - 1);
        continue;
      }
      if (last == ')') {
        final opens = '('.allMatches(value).length;
        final closes = ')'.allMatches(value).length;
        if (closes > opens) {
          value = value.substring(0, value.length - 1);
          continue;
        }
      }
      break;
    }
    return value;
  }
}
