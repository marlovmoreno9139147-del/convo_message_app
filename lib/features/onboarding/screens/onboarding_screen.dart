import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_page_indicator.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../data/onboarding_data.dart';
import '../widgets/onboarding_header.dart';
import '../widgets/onboarding_slide.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  bool get _isLastPage => _currentIndex == onboardingItems.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (_isLastPage) {
      // TODO: Navigate to Onboarding 2 once added, or to Log In screen.
      debugPrint('Onboarding completed / Next tapped on last loaded slide.');
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _handleSkip() {
    // TODO: Navigate directly to Log In / Sign Up screen.
    debugPrint('Skip tapped.');
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = onboardingItems[_currentIndex];
    // Keeps both pills visible to match Onboarding 1 while Slide 2 is pending.
    final indicatorCount = onboardingItems.length > 1
        ? onboardingItems.length
        : 2;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: OnboardingHeader(onSkip: _handleSkip),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: onboardingItems.length,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                    },
                    itemBuilder: (context, index) {
                      return OnboardingSlide(item: onboardingItems[index]);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppPageIndicator(
                  count: indicatorCount,
                  currentIndex: _currentIndex,
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: AppPrimaryButton(
                    label: currentItem.ctaLabel,
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: _handleNext,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
