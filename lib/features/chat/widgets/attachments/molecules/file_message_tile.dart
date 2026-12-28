import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../models/message_attachment.dart';
import '../atoms/attachment_progress_ring.dart';
import '../atoms/file_type_badge.dart';

class FileMessageTile extends StatelessWidget {
  const FileMessageTile({
    super.key,
    required this.attachment,
    this.onDarkSurface = false,
    this.isUploading = false,
    this.isDownloading = false,
    this.isFailed = false,
    this.onTap,
  });

  final MessageAttachment attachment;
  final bool onDarkSurface;
  final bool isUploading;
  final bool isDownloading;
  final bool isFailed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final primaryText = onDarkSurface ? Colors.white : palette.textPrimary;
    final secondaryText = onDarkSurface
        ? Colors.white.withValues(alpha: 0.8)
        : palette.textSecondary;

    final metaParts = <String>[
      if (attachment.extension.isNotEmpty) attachment.extension.toUpperCase(),
      if (attachment.formattedSize.isNotEmpty) attachment.formattedSize,
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 210, maxWidth: 280),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            FileTypeBadge(
              extension: attachment.extension,
              onDarkSurface: onDarkSurface,
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    attachment.fileName.isNotEmpty
                        ? attachment.fileName
                        : 'Attachment',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                      height: 1.25,
                    ),
                  ),
                  if (metaParts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      metaParts.join(' • '),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11.5,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (isUploading || isDownloading || isFailed)
              AttachmentProgressRing(
                isFailed: isFailed,
                size: 28,
                strokeWidth: 2,
                backgroundColor: onDarkSurface
                    ? Colors.white.withValues(alpha: 0.2)
                    : palette.searchFill,
                color: onDarkSurface ? Colors.white : palette.primary,
              )
            else
              Icon(Icons.download_rounded, size: 20, color: secondaryText),
          ],
        ),
      ),
    );
  }
}
