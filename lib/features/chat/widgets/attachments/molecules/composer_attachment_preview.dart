import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../models/message_attachment.dart';
import '../../../services/attachment_picker_service.dart';
import '../atoms/file_type_badge.dart';
import '../atoms/link_favicon_box.dart';

class ComposerAttachmentPreview extends StatelessWidget {
  const ComposerAttachmentPreview({
    super.key,
    required this.onDismiss,
    this.stagedAttachment,
    this.linkPreview,
    this.isLoadingLink = false,
  });

  final PickedAttachment? stagedAttachment;
  final MessageLinkPreview? linkPreview;
  final bool isLoadingLink;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(color: palette.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          Expanded(child: _buildContent(palette)),
          const SizedBox(width: AppSpacing.sm),
          InkWell(
            onTap: onDismiss,
            borderRadius: BorderRadius.circular(100),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: palette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ConvoPalette palette) {
    final attachment = stagedAttachment;
    if (attachment != null) {
      if (attachment.kind == PickedAttachmentKind.image) {
        return Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                attachment.bytes,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    attachment.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.chatTitle.copyWith(
                      fontSize: 13.5,
                      color: palette.textPrimary,
                    ),
                  ),
                  Text(
                    'Photo • ${attachment.formattedSize}',
                    style: AppTextStyles.captionMuted.copyWith(
                      fontSize: 11.5,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }

      return Row(
        children: [
          FileTypeBadge(extension: attachment.extension, size: 40),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  attachment.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.chatTitle.copyWith(
                    fontSize: 13.5,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  attachment.formattedSize,
                  style: AppTextStyles.captionMuted.copyWith(
                    fontSize: 11.5,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (isLoadingLink) {
      return Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Fetching link preview…',
            style: AppTextStyles.captionMuted.copyWith(
              color: palette.textMuted,
            ),
          ),
        ],
      );
    }

    final preview = linkPreview;
    return Row(
      children: [
        if (preview != null && preview.imageUrl.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              preview.imageUrl,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const LinkFaviconBox(size: 36),
            ),
          )
        else
          const LinkFaviconBox(size: 36),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                (preview?.title.isNotEmpty ?? false)
                    ? preview!.title
                    : (preview?.url ?? ''),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.chatTitle.copyWith(
                  fontSize: 13,
                  color: palette.textPrimary,
                ),
              ),
              Text(
                preview?.domain ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.captionMuted.copyWith(
                  fontSize: 11.5,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
