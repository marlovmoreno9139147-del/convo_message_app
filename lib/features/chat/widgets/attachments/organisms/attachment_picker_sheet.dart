import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../molecules/attachment_option_tile.dart';

enum AttachmentPickerAction { camera, gallery, file }

Future<AttachmentPickerAction?> showAttachmentPickerSheet(
  BuildContext context,
) {
  final palette = context.palette;

  return showModalBottomSheet<AttachmentPickerAction>(
    context: context,
    backgroundColor: palette.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const AttachmentPickerSheet(),
  );
}

class AttachmentPickerSheet extends StatelessWidget {
  const AttachmentPickerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.s12,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.cardBorder,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(
                'Share',
                style: AppTextStyles.chatTitle.copyWith(
                  fontSize: 16,
                  color: palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AttachmentOptionTile(
              icon: Icons.photo_library_rounded,
              iconBackground: palette.primary.withValues(alpha: 0.14),
              iconColor: palette.primary,
              title: 'Photo from gallery',
              subtitle: 'JPG, PNG, or WebP up to 10 MB',
              onTap: () =>
                  Navigator.pop(context, AttachmentPickerAction.gallery),
            ),
            AttachmentOptionTile(
              icon: Icons.photo_camera_rounded,
              iconBackground: palette.success.withValues(alpha: 0.14),
              iconColor: palette.success,
              title: 'Take a photo',
              subtitle: 'Capture and send with the camera',
              onTap: () =>
                  Navigator.pop(context, AttachmentPickerAction.camera),
            ),
            AttachmentOptionTile(
              icon: Icons.attach_file_rounded,
              iconBackground: const Color(0xFF8B5CF6).withValues(alpha: 0.14),
              iconColor: const Color(0xFF8B5CF6),
              title: 'Document or file',
              subtitle: 'PDF, Office docs, TXT, CSV, ZIP up to 10 MB',
              onTap: () => Navigator.pop(context, AttachmentPickerAction.file),
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(
                'Tip: Paste any URL directly into the message box to attach a link preview.',
                style: AppTextStyles.captionMuted.copyWith(
                  fontSize: 11.5,
                  color: palette.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}