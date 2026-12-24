abstract final class CloudinaryConfig {
  static const String cloudName = 'rolx0z4b';
  static const String avatarUploadPreset = 'convo_profile';
  static const String storyUploadPreset = avatarUploadPreset;

  static Uri get imageUploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/rolx0z4b/image/upload');
}
