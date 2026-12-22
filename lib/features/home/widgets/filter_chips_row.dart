import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_filter_chip.dart';
import '../models/chat_filter.dart';

class FilterChipsRow extends StatelessWidget {
  const FilterChipsRow({
    super.key,
    required this.selectedFilter,
    required this.onFilterSelected,
  });

  final ChatFilter selectedFilter;
  final ValueChanged<ChatFilter> onFilterSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (int i = 0; i < ChatFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            AppFilterChip(
              label: ChatFilter.values[i].label,
              isSelected: selectedFilter == ChatFilter.values[i],
              onTap: () => onFilterSelected(ChatFilter.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}
