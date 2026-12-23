import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_filter_chip.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/services/auth_service.dart';
import '../models/support_ticket.dart';
import '../models/user_profile.dart';
import '../services/support_service.dart';
import '../widgets/edit_profile_text_field.dart';

class ReportProblemScreen extends StatefulWidget {
  const ReportProblemScreen({
    super.key,
    this.initialProfile,
    this.initialCategory = SupportCategory.bug,
  });

  final UserProfile? initialProfile;
  final SupportCategory initialCategory;

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  final AuthService _authService = AuthService();
  final SupportService _supportService = SupportService();

  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  late SupportCategory _selectedCategory = widget.initialCategory;
  bool _isSubmitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  bool get _hasDraft =>
      _subjectController.text.trim().isNotEmpty ||
      _messageController.text.trim().isNotEmpty;

  String? get _subjectError {
    if (!_submitted) return null;
    final len = _subjectController.text.trim().length;
    if (len < SupportService.minSubjectLength) {
      return 'Enter at least ${SupportService.minSubjectLength} characters.';
    }
    return null;
  }

  String? get _messageError {
    if (!_submitted) return null;
    final len = _messageController.text.trim().length;
    if (len < SupportService.minMessageLength) {
      return 'Please describe the issue (${SupportService.minMessageLength}+ characters).';
    }
    return null;
  }

  bool get _canSubmit {
    if (_isSubmitting) return false;
    return _subjectController.text.trim().length >=
            SupportService.minSubjectLength &&
        _messageController.text.trim().length >=
            SupportService.minMessageLength;
  }

  Future<void> _confirmDiscardAndPop() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = dialogContext.palette;

        return AlertDialog(
          backgroundColor: palette.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            side: BorderSide(color: palette.cardBorder),
          ),
          title: Text(
            'Discard report?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'You have unsent details. Leave without submitting?',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.sectionLabel,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Keep writing',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Discard',
                style: AppTextStyles.dangerButtonLabel.copyWith(
                  color: palette.dangerText,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _handleBackTap() {
    if (_isSubmitting) return;
    if (!_hasDraft) {
      Navigator.of(context).pop();
      return;
    }
    _confirmDiscardAndPop();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_canSubmit) return;

    setState(() => _isSubmitting = true);
    try {
      final profile = widget.initialProfile;
      final user = _authService.currentUser;

      await _supportService.submitTicket(
        category: _selectedCategory,
        subject: _subjectController.text,
        message: _messageController.text,
        displayName: profile?.displayName ?? user?.displayName,
        email: (profile?.email.isNotEmpty == true)
            ? profile!.email
            : user?.email,
      );

      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Thanks! Your report has been sent.');
      Navigator.of(context).pop(true);
    } on SupportFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not send your report right now.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final profileEmail = widget.initialProfile?.email.trim() ?? '';
    final contactEmail = profileEmail.isNotEmpty
        ? profileEmail
        : (_authService.currentUser?.email ?? 'your account');
    final title = _selectedCategory == SupportCategory.feedback
        ? 'Send feedback'
        : 'Report a problem';

    return PopScope(
      canPop: !_hasDraft && !_isSubmitting,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _isSubmitting) return;
        await _confirmDiscardAndPop();
      },
      child: Scaffold(
        backgroundColor: palette.background,
        body: Column(
          children: [
            AppTopBar(title: title, onBack: _handleBackTap),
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
                          Padding(
                            padding: const EdgeInsets.only(
                              left: 2,
                              bottom: AppSpacing.sm,
                            ),
                            child: Text(
                              'CATEGORY',
                              style: AppTextStyles.sectionHeader.copyWith(
                                color: palette.sectionLabel,
                              ),
                            ),
                          ),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              for (final category in SupportCategory.values)
                                AppFilterChip(
                                  label: category.label,
                                  isSelected: _selectedCategory == category,
                                  onTap: _isSubmitting
                                      ? () {}
                                      : () => setState(
                                          () => _selectedCategory = category,
                                        ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          EditProfileTextField(
                            label: 'Subject',
                            controller: _subjectController,
                            hintText: 'Short summary of the issue or idea',
                            maxLength: SupportService.maxSubjectLength,
                            showCounter: true,
                            enabled: !_isSubmitting,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.next,
                            errorText: _subjectError,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          EditProfileTextField(
                            label: 'Details',
                            controller: _messageController,
                            hintText: 'Tell us what happened, steps to reproduce, or what we can improve',
                            maxLength: SupportService.maxMessageLength,
                            maxLines: 7,
                            minLines: 5,
                            showCounter: true,
                            enabled: !_isSubmitting,
                            textCapitalization: TextCapitalization.sentences,
                            keyboardType: TextInputType.multiline,
                            errorText: _messageError,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: palette.cardBg,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.cardRadius,
                              ),
                              border: Border.all(color: palette.cardDivider),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: palette.sectionLabel,
                                ),
                                const SizedBox(width: AppSpacing.s12),
                                Expanded(
                                  child: Text(
                                    'Submitted with $contactEmail plus basic device platform info so we can follow up accurately.',
                                    style: AppTextStyles.settingsSubtitle
                                        .copyWith(color: palette.sectionLabel),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppPrimaryButton(
                            label: _isSubmitting
                                ? 'Sending...'
                                : 'Submit Request',
                            onPressed: _canSubmit ? _handleSubmit : null,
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
      ),
    );
  }
}
