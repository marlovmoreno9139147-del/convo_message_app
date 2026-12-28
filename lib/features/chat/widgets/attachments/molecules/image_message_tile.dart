import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../../core/theme/convo_palette.dart';
import '../../../models/message_attachment.dart';
import '../atoms/attachment_progress_ring.dart';
import '../atoms/media_timestamp_pill.dart';

class ImageMessageTile extends StatelessWidget {
  const ImageMessageTile({
    super.key,
    required this.attachment,
    this.localBytes,
    this.heroTag,
    this.isUploading = false,
    this.isFailed = false,
    this.timestampLabel,
    this.onTap,
  });

  final MessageAttachment? attachment;
  final Uint8List? localBytes;
  final String? heroTag;
  final bool isUploading;
  final bool isFailed;
  final String? timestampLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ratio = attachment?.aspectRatio ?? 1.0;

    Widget image;
    if (localBytes != null) {
      image = Image.memory(
        localBytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if (attachment != null && attachment!.url.isNotEmpty) {
      image = Image.network(
        attachment!.url,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return ColoredBox(
            color: palette.searchFill,
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => ColoredBox(
          color: palette.searchFill,
          child: Center(
            child: Icon(
              Icons.broken_image_rounded,
              color: palette.textMuted,
              size: 28,
            ),
          ),
        ),
      );
    } else {
      image = ColoredBox(
        color: palette.searchFill,
        child: Center(
          child: Icon(Icons.image_outlined, color: palette.textMuted, size: 28),
        ),
      );
    }

    if (heroTag != null && heroTag!.isNotEmpty) {
      image = Hero(tag: heroTag!, child: image);
    }

    return GestureDetector(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 160,
          minHeight: 120,
          maxHeight: 280,
        ),
        child: AspectRatio(
          aspectRatio: ratio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
              if (isUploading || isFailed)
                ColoredBox(
                  color: Colors.black.withValues(alpha: 0.28),
                  child: Center(
                    child: AttachmentProgressRing(isFailed: isFailed),
                  ),
                ),
              if (timestampLabel != null &&
                  timestampLabel!.isNotEmpty &&
                  !isUploading &&
                  !isFailed)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: MediaTimestampPill(label: timestampLabel!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
