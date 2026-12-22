import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../models/privacy_settings.dart';

class PrivacyChoiceScreen extends StatelessWidget {
  const PrivacyChoiceScreen({
    super.key,
    required this.title,
    required this.description,
    required this.selected,
    required this.options,
  });

  final String title;
  final String description;
  final PrivacyAudience selected;
  final List<PrivacyAudience> options;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSpacing.cardRadius);

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          AppTopBar(title: title),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          description,
                          style: AppTextStyles.settingsSubtitle.copyWith(
                            color: palette.sectionLabel,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Container(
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
                                  for (int i = 0; i < options.length; i++) ...[
                                    _AudienceOptionRow(
                                      option: options[i],
                                      isSelected: options[i] == selected,
                                      onTap: () =>
                                          Navigator.of(context).pop(options[i]),
                                    ),
                                    if (i < options.length - 1)
                                      Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: palette.cardDivider,
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _AudienceOptionRow extends StatelessWidget {
  const _AudienceOptionRow({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final PrivacyAudience option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 15,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    option.description,
                    style: AppTextStyles.settingsSubtitle.copyWith(
                      color: palette.sectionLabel,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 22,
              color: isSelected ? palette.primary : palette.chevron,
            ),
          ],
        ),
      ),
    );
  }
}
