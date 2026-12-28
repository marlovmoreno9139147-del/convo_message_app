enum ChatMessageType {
  text('text'),
  image('image'),
  voice('voice'),
  file('file'),
  link('link');

  const ChatMessageType(this.value);
  final String value;

  static ChatMessageType fromValue(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'image' => ChatMessageType.image,
      'voice' => ChatMessageType.voice,
      'file' => ChatMessageType.file,
      'link' => ChatMessageType.link,
      _ => ChatMessageType.text,
    };
  }
}

/// Client-only status used for optimistic pending bubbles (not stored in Firestore).
enum MessageUploadStatus { sending, sent, failed }

class MessageAttachment {
  const MessageAttachment({
    required this.url,
    this.publicId = '',
    this.fileName = '',
    this.mimeType = '',
    this.sizeBytes,
    this.width,
    this.height,
    this.durationMs,
    this.waveform = const <double>[],
  });

  final String url;
  final String publicId;
  final String fileName;
  final String mimeType;
  final int? sizeBytes;
  final int? width;
  final int? height;
  final int? durationMs;

  /// Normalized audio bar heights between `0.0` and `1.0`.
  final List<double> waveform;

  String get extension {
    final dot = fileName.lastIndexOf('.');
    if (dot == -1 || dot == fileName.length - 1) return '';
    return fileName.substring(dot + 1).toLowerCase();
  }

  /// Clamped aspect ratio so extreme portrait/panorama images stay balanced.
  double? get aspectRatio {
    final w = width;
    final h = height;
    if (w == null || h == null || w <= 0 || h <= 0) return null;
    return (w / h).clamp(0.6, 1.8);
  }

  String get formattedSize {
    final bytes = sizeBytes;
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get formattedDuration {
    final ms = durationMs;
    if (ms == null || ms <= 0) return '0:00';
    final totalSeconds = (ms / 1000).round();
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  factory MessageAttachment.fromMap(Map<dynamic, dynamic> map) {
    final rawWaveform = map['waveform'];
    final waveform = rawWaveform is List
        ? rawWaveform
            .whereType<num>()
            .map((v) => v.toDouble().clamp(0.0, 1.0))
            .toList()
        : const <double>[];

    return MessageAttachment(
      url: (map['url'] as String?) ?? '',
      publicId: (map['publicId'] as String?) ?? '',
      fileName: (map['fileName'] as String?) ?? '',
      mimeType: (map['mimeType'] as String?) ?? '',
      sizeBytes: (map['sizeBytes'] as num?)?.toInt(),
      width: (map['width'] as num?)?.toInt(),
      height: (map['height'] as num?)?.toInt(),
      durationMs: (map['durationMs'] as num?)?.toInt(),
      waveform: waveform,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'url': url,
      if (publicId.isNotEmpty) 'publicId': publicId,
      if (fileName.isNotEmpty) 'fileName': fileName,
      if (mimeType.isNotEmpty) 'mimeType': mimeType,
      if (sizeBytes != null) 'sizeBytes': sizeBytes,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationMs != null) 'durationMs': durationMs,
      if (waveform.isNotEmpty) 'waveform': waveform,
    };
  }
}

class MessageLinkPreview {
  const MessageLinkPreview({
    required this.url,
    this.title = '',
    this.description = '',
    this.imageUrl = '',
    this.domain = '',
  });

  final String url;
  final String title;
  final String description;
  final String imageUrl;
  final String domain;

  bool get hasMetadata =>
      title.isNotEmpty || description.isNotEmpty || imageUrl.isNotEmpty;

  factory MessageLinkPreview.fromMap(Map<dynamic, dynamic> map) {
    return MessageLinkPreview(
      url: (map['url'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      imageUrl: (map['imageUrl'] as String?) ?? '',
      domain: (map['domain'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'url': url,
      if (title.isNotEmpty) 'title': title,
      if (description.isNotEmpty) 'description': description,
      if (imageUrl.isNotEmpty) 'imageUrl': imageUrl,
      if (domain.isNotEmpty) 'domain': domain,
    };
  }
}