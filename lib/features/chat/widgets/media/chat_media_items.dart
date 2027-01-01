import '../../models/chat_message.dart';

enum SharedMediaKind { image, document, link }

class SharedMediaItem {
  const SharedMediaItem({
    required this.messageId,
    required this.kind,
    required this.url,
    required this.label,
    required this.subtitle,
    this.createdAt,
  });

  final String messageId;
  final SharedMediaKind kind;
  final String url;
  final String label;
  final String subtitle;
  final DateTime? createdAt;
}

class SharedMediaCollection {
  const SharedMediaCollection({
    required this.images,
    required this.documents,
    required this.links,
  });

  final List<SharedMediaItem> images;
  final List<SharedMediaItem> documents;
  final List<SharedMediaItem> links;

  static const SharedMediaCollection empty = SharedMediaCollection(
    images: <SharedMediaItem>[],
    documents: <SharedMediaItem>[],
    links: <SharedMediaItem>[],
  );

  static final RegExp _urlRegex = RegExp(
    r'https?://[^\s<>")]+',
    caseSensitive: false,
  );

  static const Set<String> _imageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'heic',
    'bmp',
  };

  static const Set<String> _documentExtensions = {
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'txt',
    'csv',
    'zip',
    'rar',
    '7z',
  };

  static String _extensionOf(String url) {
    final uri = Uri.tryParse(url);
    final path = (uri?.path ?? url).toLowerCase();
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return '';
    return path.substring(dot + 1);
  }

  static String _fileNameOf(String url) {
    final uri = Uri.tryParse(url);
    final segments = uri?.pathSegments ?? const <String>[];
    if (segments.isEmpty) return 'Shared file';
    final last = Uri.decodeComponent(segments.last).trim();
    return last.isNotEmpty ? last : 'Shared file';
  }

  static String _hostOf(String url) {
    final uri = Uri.tryParse(url);
    final host = uri?.host.trim() ?? '';
    if (host.startsWith('www.')) return host.substring(4);
    return host.isNotEmpty ? host : url;
  }

  /// Extracts images, documents, and links from visible chat messages.
  static SharedMediaCollection fromMessages(List<ChatMessage> messages) {
    final images = <SharedMediaItem>[];
    final documents = <SharedMediaItem>[];
    final links = <SharedMediaItem>[];

    for (final msg in messages) {
      final type = msg.type.toLowerCase();
      final text = msg.text.trim();
      final attachmentUrl = msg.attachment?.url.trim() ?? '';
      final attachmentFileName = msg.attachment?.fileName.trim() ?? '';

      if (type == 'image') {
        final imageUrl = attachmentUrl.isNotEmpty
            ? attachmentUrl
            : (text.startsWith('http') ? text : '');
        if (imageUrl.isEmpty) continue;

        images.add(
          SharedMediaItem(
            messageId: msg.id,
            kind: SharedMediaKind.image,
            url: imageUrl,
            label: attachmentFileName.isNotEmpty
                ? attachmentFileName
                : _fileNameOf(imageUrl),
            subtitle: _hostOf(imageUrl),
            createdAt: msg.createdAt,
          ),
        );
        continue;
      }

      if (type == 'file' || type == 'document') {
        final fileUrl = attachmentUrl.isNotEmpty
            ? attachmentUrl
            : (text.startsWith('http') ? text : '');
        if (fileUrl.isEmpty) continue;

        final ext = _extensionOf(
          attachmentFileName.isNotEmpty ? attachmentFileName : fileUrl,
        );
        documents.add(
          SharedMediaItem(
            messageId: msg.id,
            kind: SharedMediaKind.document,
            url: fileUrl,
            label: attachmentFileName.isNotEmpty
                ? attachmentFileName
                : _fileNameOf(fileUrl),
            subtitle: ext.isNotEmpty ? ext.toUpperCase() : 'FILE',
            createdAt: msg.createdAt,
          ),
        );
        continue;
      }

      if (text.isEmpty) continue;

      for (final match in _urlRegex.allMatches(text)) {
        final rawUrl = match.group(0);
        if (rawUrl == null || rawUrl.isEmpty) continue;
        final cleanedUrl = rawUrl.replaceAll(RegExp(r'[.,;:!?]+$'), '');
        final ext = _extensionOf(cleanedUrl);

        if (_imageExtensions.contains(ext)) {
          images.add(
            SharedMediaItem(
              messageId: msg.id,
              kind: SharedMediaKind.image,
              url: cleanedUrl,
              label: _fileNameOf(cleanedUrl),
              subtitle: _hostOf(cleanedUrl),
              createdAt: msg.createdAt,
            ),
          );
        } else if (_documentExtensions.contains(ext)) {
          documents.add(
            SharedMediaItem(
              messageId: msg.id,
              kind: SharedMediaKind.document,
              url: cleanedUrl,
              label: _fileNameOf(cleanedUrl),
              subtitle: ext.toUpperCase(),
              createdAt: msg.createdAt,
            ),
          );
        } else {
          links.add(
            SharedMediaItem(
              messageId: msg.id,
              kind: SharedMediaKind.link,
              url: cleanedUrl,
              label: _hostOf(cleanedUrl),
              subtitle: cleanedUrl,
              createdAt: msg.createdAt,
            ),
          );
        }
      }
    }

    return SharedMediaCollection(
      images: images,
      documents: documents,
      links: links,
    );
  }
}
