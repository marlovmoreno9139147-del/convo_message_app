import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../core/utils/url_utils.dart';
import '../models/message_attachment.dart';

class LinkPreviewService {
  LinkPreviewService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, MessageLinkPreview?> _cache =
      <String, MessageLinkPreview?>{};

  static const int _maxHtmlBytes = 256 * 1024;
  static const Duration _timeout = Duration(seconds: 5);

  Future<MessageLinkPreview?> fetchPreview(String rawUrl) async {
    final uri = UrlUtils.normalizeHttpUri(rawUrl);
    if (uri == null) return null;

    final normalized = uri.toString();
    if (_cache.containsKey(normalized)) {
      return _cache[normalized];
    }

    final domain = UrlUtils.displayDomain(normalized);
    if (kIsWeb) {
      // Browser CORS blocks direct HTML fetches from arbitrary origins.
      final fallback = MessageLinkPreview(url: normalized, domain: domain);
      _cache[normalized] = fallback;
      return fallback;
    }

    try {
      final request = http.Request('GET', uri)
        ..headers['User-Agent'] = 'Mozilla/5.0 ConvoLinkPreview/1.0'
        ..headers['Accept'] = 'text/html,application/xhtml+xml';

      final streamed = await _client.send(request).timeout(_timeout);
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        return _cacheFallback(normalized, domain);
      }

      final contentType = (streamed.headers['content-type'] ?? '')
          .toLowerCase();
      if (contentType.isNotEmpty && !contentType.contains('html')) {
        return _cacheFallback(normalized, domain);
      }

      final buffer = <int>[];
      await for (final chunk in streamed.stream.timeout(_timeout)) {
        buffer.addAll(chunk);
        if (buffer.length >= _maxHtmlBytes) break;
      }

      final htmlBody = utf8.decode(buffer, allowMalformed: true);
      final doc = html_parser.parse(htmlBody);

      String readMeta(List<String> selectors) {
        for (final selector in selectors) {
          final value =
              doc.querySelector(selector)?.attributes['content']?.trim() ?? '';
          if (value.isNotEmpty) return _collapseWhitespace(value);
        }
        return '';
      }

      var title = readMeta(const [
        'meta[property="og:title"]',
        'meta[name="twitter:title"]',
      ]);
      if (title.isEmpty) {
        title = _collapseWhitespace(doc.querySelector('title')?.text ?? '');
      }

      final description = readMeta(const [
        'meta[property="og:description"]',
        'meta[name="twitter:description"]',
        'meta[name="description"]',
      ]);

      final rawImage = readMeta(const [
        'meta[property="og:image"]',
        'meta[property="og:image:secure_url"]',
        'meta[name="twitter:image"]',
      ]);

      var imageUrl = '';
      if (rawImage.isNotEmpty) {
        final resolved = uri.resolve(rawImage);
        if (resolved.scheme == 'https' || resolved.scheme == 'http') {
          imageUrl = resolved.toString();
        }
      }

      final preview = MessageLinkPreview(
        url: normalized,
        title: title.length > 140 ? '${title.substring(0, 140)}…' : title,
        description: description.length > 220
            ? '${description.substring(0, 220)}…'
            : description,
        imageUrl: imageUrl,
        domain: domain,
      );
      _cache[normalized] = preview;
      return preview;
    } catch (_) {
      return _cacheFallback(normalized, domain);
    }
  }

  MessageLinkPreview _cacheFallback(String url, String domain) {
    final fallback = MessageLinkPreview(url: url, domain: domain);
    _cache[url] = fallback;
    return fallback;
  }

  String _collapseWhitespace(String value) =>
      value.replaceAll(RegExp(r'\s+'), ' ').trim();

  void dispose() => _client.close();
}
