import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_circle_fab.dart';
import '../../../shared/widgets/atoms/app_nav_bar.dart';

class HomeBottomBar extends StatelessWidget {
  const HomeBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.onAddPressed,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onAddPressed;

  static const List<AppNavItem> _items = [
    AppNavItem(icon: Icons.sms_outlined, semanticLabel: 'Chats'),
    AppNavItem(icon: Icons.people_outline_rounded, semanticLabel: 'Friends'),
    AppNavItem(
      icon: Icons.notifications_none_rounded,
      semanticLabel: 'Notifications',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppNavBar(
            items: _items,
            selectedIndex: selectedIndex,
            onItemSelected: onTabSelected,
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        AppCircleFab(
          icon: Icons.add_rounded,
          tooltip: 'New chat',
          onPressed: onAddPressed,
        ),
      ],
    );
  }
}
