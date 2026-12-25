import 'package:flutter/material.dart';

import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../shared/widgets/atoms/app_avatar.dart';
import '../../../../profile/models/user_profile.dart';

class GroupSelectedMemberChip extends StatelessWidget {
  const GroupSelectedMemberChip({
    super.key,
    required this.user,
    required this.onRemove,
  });

  final UserProfile user;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: palette.cardBg,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        onTap: onRemove,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: palette.cardBorder, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppAvatar(
                size: 26,
                imageUrl: user.hasPhoto ? user.photoUrl : null,
              ),
              const SizedBox(width: 7),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Text(
                  user.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Icon(
                Icons.close_rounded,
                size: 14,
                color: palette.sectionLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
