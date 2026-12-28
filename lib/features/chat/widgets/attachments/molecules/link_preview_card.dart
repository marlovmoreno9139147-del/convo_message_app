import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../models/message_attachment.dart';
import '../atoms/link_favicon_box.dart';

class LinkPreviewCard extends StatelessWidget {
  const LinkPreviewCard({
    super.key,
    required this.preview,
    this.onDarkSurface = false,
    this.onTap,
  });

  final MessageLinkPreview preview;
  final bool onDarkSurface;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final cardBg = onDarkSurface
        ? Colors.black.withValues(alpha: 0.16)
        : palette.inputFill;
    final cardBorder = onDarkSurface
        ? Colors.white.withValues(alpha: 0.18)
        : palette.cardBorder;
    final titleColor = onDarkSurface ? Colors.white : palette.textPrimary;
    final descColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.82)
        : palette.textSecondary;
    final domainColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.72)
        : palette.link;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cardBorder, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (preview.imageUrl.isNotEmpty)
                AspectRatio(
                  aspectRatio: 1.9,
                  child: Image.network(
                    preview.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        LinkFaviconBox(onDarkSurface: onDarkSurface, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            preview.domain.isNotEmpty
                                ? preview.domain
                                : preview.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: domainColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (preview.title.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        preview.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                          height: 1.3,
                        ),
                      ),
                    ],
                    if (preview.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        preview.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 12,
                          color: descColor,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
