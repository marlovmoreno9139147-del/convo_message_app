import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';

class GroupCreateBottomDock extends StatelessWidget {
  const GroupCreateBottomDock({
    super.key,
    required this.selectedCount,
    required this.isCreating,
    required this.onCreatePressed,
    this.minMembers = 2,
  });

  final int selectedCount;
  final bool isCreating;
  final VoidCallback onCreatePressed;
  final int minMembers;

  bool get _canCreate => selectedCount >= minMembers && !isCreating;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final buttonBg = context.isDarkMode
        ? const Color(0xFF93B4FF)
        : palette.primary;
    final buttonFg = context.isDarkMode
        ? const Color(0xFF0F172A)
        : Colors.white;

    final helperText = selectedCount >= minMembers
        ? 'Ready to create with $selectedCount ${selectedCount == 1 ? 'member' : 'members'}'
        : 'Select at least $minMembers people to create a group';

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.s12,
        AppSpacing.lg,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(
          top: BorderSide(color: palette.cardDivider, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            helperText,
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              color: selectedCount >= minMembers
                  ? palette.textSecondary
                  : palette.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            height: AppSpacing.buttonHeight,
            child: ElevatedButton(
              onPressed: _canCreate ? onCreatePressed : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonBg,
                foregroundColor: buttonFg,
                disabledBackgroundColor: palette.searchFill,
                disabledForegroundColor: palette.textMuted,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                ),
              ),
              child: isCreating
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: buttonFg,
                      ),
                    )
                  : Text(
                      'Create Group',
                      style: AppTextStyles.buttonLabel.copyWith(
                        fontSize: 16.5,
                        color: _canCreate ? buttonFg : palette.textMuted,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
