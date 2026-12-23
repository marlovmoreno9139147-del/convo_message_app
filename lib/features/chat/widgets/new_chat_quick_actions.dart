import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/convo_palette.dart';
import 'new_chat_action_tile.dart';

class NewChatQuickActions extends StatelessWidget {
  const NewChatQuickActions({
    super.key,
    required this.onCreateGroupChat,
    required this.onConvoAiTap,
  });

  final VoidCallback onCreateGroupChat;
  final VoidCallback onConvoAiTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSpacing.cardRadius);

    return Container(
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: radius,
        border: Border.all(color: palette.cardBorder),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
              NewChatActionTile(
                leading: Icon(
                  Icons.people_outline_rounded,
                  size: 22,
                  color: palette.primary,
                ),
                title: 'Create group chat',
                subtitle: 'Start a chat with multiple people',
                onTap: onCreateGroupChat,
              ),
              Divider(height: 1, thickness: 1, color: palette.cardDivider),
              NewChatActionTile(
                iconBackgroundColor: palette.searchFill,
                leading: Image.asset(
                  AppAssets.logo,
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                ),
                title: 'Convo AI',
                subtitle: 'Ask questions or brainstorm ideas',
                onTap: onConvoAiTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
