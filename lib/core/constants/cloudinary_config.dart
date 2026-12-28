abstract final class CloudinaryConfig {
  static const String cloudName = 'rolx0z4b';
  static const String avatarUploadPreset = 'convo_profile';
  static const String storyUploadPreset = avatarUploadPreset;

  /// Create an unsigned preset in Cloudinary with Resource Type set to "Auto"
  /// so images, voice notes (.m4a/.aac), and raw documents (.pdf/.docx/.zip)
  /// are all accepted.
  static const String chatAttachmentUploadPreset = 'convo_attachments';

  static Uri get imageUploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

  static Uri get audioUploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/video/upload');

  static Uri get rawUploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/raw/upload');
}
