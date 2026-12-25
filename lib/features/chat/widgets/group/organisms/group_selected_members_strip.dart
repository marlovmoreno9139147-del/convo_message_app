import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../profile/models/user_profile.dart';
import '../molecules/group_selected_member_chip.dart';

class GroupSelectedMembersStrip extends StatelessWidget {
  const GroupSelectedMembersStrip({
    super.key,
    required this.selectedMembers,
    required this.onRemoveMember,
  });

  final List<UserProfile> selectedMembers;
  final ValueChanged<UserProfile> onRemoveMember;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: selectedMembers.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s12),
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  itemCount: selectedMembers.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final member = selectedMembers[index];
                    return GroupSelectedMemberChip(
                      key: ValueKey('sel_${member.uid}'),
                      user: member,
                      onRemove: () => onRemoveMember(member),
                    );
                  },
                ),
              ),
            ),
    );
  }
}
