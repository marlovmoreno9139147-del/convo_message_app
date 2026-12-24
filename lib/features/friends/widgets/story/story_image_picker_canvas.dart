import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import 'atoms/story_caption_pill.dart';
import 'atoms/story_icon_action.dart';

/// Molecule: gallery-only portrait image picker & live story preview canvas.
class StoryImagePickerCanvas extends StatelessWidget {
  const StoryImagePickerCanvas({
    super.key,
    required this.imageBytes,
    required this.captionPreview,
    required this.isBusy,
    required this.onPickTap,
    required this.onRemoveTap,
  });

  final Uint8List? imageBytes;
  final String captionPreview;
  final bool isBusy;
  final VoidCallback onPickTap;
  final VoidCallback onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(22);
    final hasImage = imageBytes != null;

    return AspectRatio(
      aspectRatio: 3 / 4,
      child: Material(
        color: palette.cardBg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isBusy ? null : onPickTap,
          borderRadius: radius,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: hasImage ? Colors.transparent : palette.cardBorder,
                width: 1.2,
              ),
            ),
            child: hasImage
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: Colors.black,
                        child: Image.memory(imageBytes!, fit: BoxFit.contain),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x66000000),
                              Colors.transparent,
                              Colors.transparent,
                              Color(0x88000000),
                            ],
                            stops: [0.0, 0.2, 0.72, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.s12,
                        right: AppSpacing.s12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StoryIconAction(
                              icon: Icons.photo_library_outlined,
                              tooltip: 'Change photo',
                              onPressed: isBusy ? null : onPickTap,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            StoryIconAction(
                              icon: Icons.close_rounded,
                              tooltip: 'Remove photo',
                              onPressed: isBusy ? null : onRemoveTap,
                            ),
                          ],
                        ),
                      ),
                      if (captionPreview.trim().isNotEmpty)
                        Positioned(
                          left: AppSpacing.md,
                          right: AppSpacing.md,
                          bottom: AppSpacing.md,
                          child: StoryCaptionPill(text: captionPreview),
                        ),
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: palette.primary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Icon(
                            Icons.add_photo_alternate_rounded,
                            size: 32,
                            color: palette.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Select a photo from gallery',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.settingsTitle.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'JPEG, PNG, or WebP up to 5 MB',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.settingsSubtitle.copyWith(
                            color: palette.sectionLabel,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: palette.searchFill,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: palette.cardBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.photo_library_outlined,
                                size: 17,
                                color: palette.textPrimary,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                'Choose photo',
                                style: AppTextStyles.toggleLabel.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
