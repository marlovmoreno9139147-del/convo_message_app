import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../atoms/notification_action_button.dart';

class NotificationRequestActions extends StatelessWidget {
  const NotificationRequestActions({
    super.key,
    required this.acceptLabel,
    required this.declineLabel,
    required this.onAccept,
    required this.onDecline,
    this.isAccepting = false,
    this.isDeclining = false,
  });

  final String acceptLabel;
  final String declineLabel;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final bool isAccepting;
  final bool isDeclining;

  @override
  Widget build(BuildContext context) {
    final busy = isAccepting || isDeclining;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NotificationActionButton(
          label: acceptLabel,
          isPrimary: true,
          isLoading: isAccepting,
          onPressed: busy ? null : onAccept,
        ),
        const SizedBox(width: AppSpacing.sm),
        NotificationActionButton(
          label: declineLabel,
          isPrimary: false,
          isLoading: isDeclining,
          onPressed: busy ? null : onDecline,
        ),
      ],
    );
  }
}
