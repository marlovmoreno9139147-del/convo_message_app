import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_filter_chip.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../data/help_faqs.dart';
import '../widgets/faq_accordion_tile.dart';
import '../widgets/profile_section_card.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Map<String, List<FaqItem>> get _groupedResults {
    final normalized = _query.trim().toLowerCase();
    final grouped = <String, List<FaqItem>>{};

    for (final item in HelpFaqs.items) {
      final matchesCategory =
          _selectedCategory == 'All' || item.category == _selectedCategory;
      final matchesQuery =
          normalized.isEmpty ||
          item.question.toLowerCase().contains(normalized) ||
          item.answer.toLowerCase().contains(normalized) ||
          item.category.toLowerCase().contains(normalized);

      if (matchesCategory && matchesQuery) {
        grouped.putIfAbsent(item.category, () => []).add(item);
      }
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final grouped = _groupedResults;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'FAQs'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.s12,
                        ),
                        child: AppSearchBar(
                          controller: _searchController,
                          hintText: 'Search help topics',
                          trailingIcon: _query.isNotEmpty
                              ? Icons.close_rounded
                              : null,
                          trailingTooltip: 'Clear search',
                          onChanged: (value) => setState(() => _query = value),
                          onTrailingTap: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Row(
                          children: [
                            for (
                              int i = 0;
                              i < HelpFaqs.categories.length;
                              i++
                            ) ...[
                              if (i > 0) const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: HelpFaqs.categories[i],
                                isSelected:
                                    _selectedCategory == HelpFaqs.categories[i],
                                onTap: () => setState(
                                  () => _selectedCategory =
                                      HelpFaqs.categories[i],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        child: grouped.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.search_off_rounded,
                                        size: 40,
                                        color: palette.textMuted,
                                      ),
                                      const SizedBox(height: AppSpacing.s12),
                                      Text(
                                        'No matching answers',
                                        style: AppTextStyles.emptyTitle
                                            .copyWith(
                                              color: palette.textPrimary,
                                            ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'Try another keyword or submit a report.',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.emptySubtitle
                                            .copyWith(color: palette.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.lg,
                                  AppSpacing.xs,
                                  AppSpacing.lg,
                                  AppSpacing.lg,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final entry in grouped.entries) ...[
                                      ProfileSectionCard(
                                        title: entry.key,
                                        children: [
                                          for (final faq in entry.value)
                                            FaqAccordionTile(
                                              key: ValueKey(faq.question),
                                              question: faq.question,
                                              answer: faq.answer,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.lg),
                                    ],
                                  ],
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
