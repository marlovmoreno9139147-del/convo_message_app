import '../../../core/constants/app_assets.dart';
import '../models/onboarding_item.dart';

const List<OnboardingItem> onboardingItems = [
  OnboardingItem(
    imageAsset: AppAssets.onboardingRealtime,
    title: 'Connect seamlessly,\nchat instantly',
    description:
        'Connect with friends, teammates, and communities in real time. Share messages, media, and thoughts without boundaries.',
    ctaLabel: 'Next',
  ),
  OnboardingItem(
    imageAsset: AppAssets.onboardingCollaborate,
    title: 'Share and collaborate\nwithout limits',
    description:
        'Create group channels, host HD voice & video calls, and share large files securely in one encrypted space.',
    ctaLabel: 'Get started',
  ),
];