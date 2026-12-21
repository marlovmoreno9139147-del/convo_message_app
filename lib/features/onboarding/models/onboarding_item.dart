class OnboardingItem {
  const OnboardingItem({
    required this.imageAsset,
    required this.title,
    required this.description,
    this.ctaLabel = 'Next',
  });

  final String imageAsset;
  final String title;
  final String description;
  final String ctaLabel;
}
