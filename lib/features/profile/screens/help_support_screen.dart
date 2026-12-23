import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../models/support_ticket.dart';
import '../models/user_profile.dart';
import '../services/support_service.dart';
import '../widgets/profile_section_card.dart';
import '../widgets/profile_settings_tile.dart';
import 'faq_screen.dart';
import 'report_problem_screen.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key, this.initialProfile});

  final UserProfile? initialProfile;

  // Replace with your real support address before release.
  static const String _supportEmail = 'support@convoapp.dev';

  void _openFaqs(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const FaqScreen()));
  }

  void _openReport(BuildContext context, SupportCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportProblemScreen(
          initialProfile: initialProfile,
          initialCategory: category,
        ),
      ),
    );
  }

  Future<void> _copySupportEmail(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: _supportEmail));
    if (!context.mounted) return;
    AppSnackBar.showSuccess(context, 'Support email copied to clipboard.');
  }

  void _showLegalSheet(
    BuildContext context, {
    required String title,
    required List<String> paragraphs,
  }) {
    final palette = context.palette;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.s12,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              Text(
                title,
                style: AppTextStyles.settingsTitle.copyWith(
                  color: palette.textPrimary,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < paragraphs.length; i++) ...[
                        Text(
                          paragraphs[i],
                          style: AppTextStyles.settingsSubtitle.copyWith(
                            color: palette.textSecondary,
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                        if (i < paragraphs.length - 1)
                          const SizedBox(height: AppSpacing.s12),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(
                    'Close',
                    style: AppTextStyles.toggleLabel.copyWith(
                      color: palette.link,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    _showLegalSheet(
      context,
      title: 'Privacy Policy',
      paragraphs: const [
        'Convo stores your account profile (name, @username, bio, email, and optional photo), privacy choices, and notification settings in Firebase so your account stays synced across sessions.',
        'Theme preference (Light or Dark mode) is stored locally on your device. Support requests you submit are saved with your account email and basic platform details so issues can be reviewed.',
        'You can update your profile photo, reset your QR discovery token, adjust visibility rules, or permanently delete your account at any time from Profile.',
      ],
    );
  }

  void _showTermsOfService(BuildContext context) {
    _showLegalSheet(
      context,
      title: 'Terms of Service',
      paragraphs: const [
        'Use Convo respectfully. Do not impersonate other users, spam accounts, harass others, or share harmful or unlawful content.',
        'You are responsible for keeping your login credentials secure. If you suspect unauthorized access, update your password in Password & security or reset your QR code in Privacy.',
        'Accounts that repeatedly violate these guidelines may be restricted or removed. You may close and delete your own account at any time.',
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Help & support'),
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
                        ProfileSectionCard(
                          title: 'Get Help',
                          children: [
                            ProfileSettingsTile(
                              title: 'FAQs',
                              subtitle: 'Answers about account, privacy, and app features',
                              onTap: () => _openFaqs(context),
                            ),
                            ProfileSettingsTile(
                              title: 'Report a problem',
                              subtitle: 'Share a bug report or account issue',
                              onTap: () =>
                                  _openReport(context, SupportCategory.bug),
                            ),
                            ProfileSettingsTile(
                              title: 'Send feedback',
                              subtitle: 'Suggest new ideas or improvements',
                              onTap: () => _openReport(
                                context,
                                SupportCategory.feedback,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        ProfileSectionCard(
                          title: 'Contact',
                          children: [
                            ProfileSettingsTile(
                              title: 'Support email',
                              subtitle: _supportEmail,
                              onTap: () => _copySupportEmail(context),
                              trailing: Icon(
                                Icons.copy_rounded,
                                size: 19,
                                color: palette.chevron,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        ProfileSectionCard(
                          title: 'About Convo',
                          children: [
                            ProfileSettingsTile(
                              title: 'Privacy policy',
                              subtitle: 'How your profile and preferences are handled',
                              onTap: () => _showPrivacyPolicy(context),
                            ),
                            ProfileSettingsTile(
                              title: 'Terms of service',
                              subtitle: 'Guidelines for using Convo',
                              onTap: () => _showTermsOfService(context),
                            ),
                            ProfileSettingsTile(
                              title: 'App version',
                              subtitle: 'Current installed release',
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.inputFill,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: palette.cardDivider,
                                  ),
                                ),
                                child: Text(
                                  'v${SupportService.appVersion}',
                                  style: AppTextStyles.toggleLabel.copyWith(
                                    fontSize: 11.5,
                                    color: palette.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
