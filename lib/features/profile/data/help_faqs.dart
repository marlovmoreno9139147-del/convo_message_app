class FaqItem {
  const FaqItem({
    required this.category,
    required this.question,
    required this.answer,
  });

  final String category;
  final String question;
  final String answer;
}

abstract final class HelpFaqs {
  static const List<String> categories = [
    'All',
    'Account',
    'Privacy & Safety',
    'Stories & Chats',
    'Preferences',
  ];

  static const List<FaqItem> items = [
    FaqItem(
      category: 'Account',
      question: 'How do I change my name, @username, or bio?',
      answer: 'Go to Profile > Edit profile. Your @username is checked for availability as you type, and changes take effect as soon as you tap Save Changes.',
    ),
    FaqItem(
      category: 'Account',
      question: 'What images can I use for my profile photo?',
      answer: 'You can choose a JPEG, PNG, or WebP image up to 5 MB from your device gallery. Tap your avatar on Profile or Edit profile to change or remove it.',
    ),
    FaqItem(
      category: 'Account',
      question: 'How do I link Google, Facebook, or add a password?',
      answer: 'Open Profile > Password & security. Under Sign-in Methods, you can connect additional login options or set a password if you originally signed up with Google or Facebook.',
    ),
    FaqItem(
      category: 'Account',
      question: 'How do I permanently delete my account?',
      answer: 'Go to Profile > Password & security and tap Delete account at the bottom. You will need to re-confirm your identity and type DELETE to proceed. This action cannot be undone.',
    ),
    FaqItem(
      category: 'Privacy & Safety',
      question: 'Who can message me, view my stories, or add me to groups?',
      answer: 'Open Profile > Privacy > Who Can Interact to choose audience rules separately for message requests, story visibility, your profile photo, and group invites.',
    ),
    FaqItem(
      category: 'Privacy & Safety',
      question: 'What happens if I reset my QR code?',
      answer: 'Resetting your QR code in Profile > Privacy generates a brand-new token immediately. Anyone who scans an older screenshot or shared link will no longer be able to find you with it.',
    ),
    FaqItem(
      category: 'Privacy & Safety',
      question: 'How do I unblock someone?',
      answer: 'Navigate to Profile > Privacy > Blocked users and tap Unblock next to the person’s name. Once unblocked, they can find you and send messages again based on your privacy settings.',
    ),
    FaqItem(
      category: 'Stories & Chats',
      question: 'Can I take a photo directly inside Story creation?',
      answer: 'Story creation in Convo uses images selected directly from your device gallery rather than live camera capture. Pick any saved image you want to share when creating a story.',
    ),
    FaqItem(
      category: 'Preferences',
      question: 'How do I mute all alerts without losing my settings?',
      answer: 'Open Profile > Notifications and toggle off Allow notifications. Your individual alert, preview, sound, and vibration switches remain saved and return automatically when you turn alerts back on.',
    ),
    FaqItem(
      category: 'Preferences',
      question: 'Does Light & Dark mode stay saved after closing Convo?',
      answer: 'Yes. Switching between Light and Dark in Profile > Appearance saves your choice directly on your device so it applies automatically the next time you launch the app.',
    ),
  ];
}
