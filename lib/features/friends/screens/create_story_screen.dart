import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../services/friends_service.dart';
import '../widgets/story/story_caption_input.dart';
import '../widgets/story/story_image_picker_canvas.dart';

/// Gallery-only story creation screen (`ImageSource.gallery`).
///
/// Uploads the selected image to Cloudinary and publishes a 24-hour story
/// visible to the signed-in user's friends. Pops with `true` on success.
class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({super.key, this.friendUids, this.friendsService});

  /// Optional preloaded friend UIDs. When omitted, `FriendsService` fetches
  /// the current friends list before publishing.
  final List<String>? friendUids;
  final FriendsService? friendsService;

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _captionController = TextEditingController();

  late final FriendsService _friendsService =
      widget.friendsService ?? FriendsService();

  Uint8List? _selectedBytes;
  String? _selectedContentType;
  bool _isPosting = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    if (_isPosting) return;

    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1440,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        AppSnackBar.showError(context, 'Selected image is empty.');
        return;
      }
      if (bytes.length > FriendsService.maxStoryImageBytes) {
        AppSnackBar.showError(context, 'Image must be smaller than 5 MB.');
        return;
      }

      final contentType = _detectImageContentType(bytes, picked);
      if (contentType == null) {
        AppSnackBar.showError(
          context,
          'Only JPEG, PNG, or WebP images are supported.',
        );
        return;
      }

      setState(() {
        _selectedBytes = bytes;
        _selectedContentType = contentType;
      });
    } on MissingPluginException catch (e) {
      debugPrint('Image picker plugin not registered: $e');
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        'Photo picker is not ready. Stop the app and run a full rebuild.',
      );
    } on PlatformException catch (e) {
      debugPrint('Image picker PlatformException (${e.code}): ${e.message}');
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        'Could not open your photo gallery (${e.code}).',
      );
    } catch (e, stackTrace) {
      debugPrint('Story image pick error: $e\n$stackTrace');
      if (!mounted) return;
      AppSnackBar.showError(context, 'Failed to read selected image.');
    }
  }

  String? _detectImageContentType(Uint8List bytes, XFile file) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }

    final mime = file.mimeType?.trim().toLowerCase();
    if (mime == 'image/jpg' || mime == 'image/jpeg') return 'image/jpeg';
    if (mime == 'image/png' || mime == 'image/webp') return mime;

    final path = (file.name.isNotEmpty ? file.name : file.path).toLowerCase();
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) return 'image/jpeg';
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.webp')) return 'image/webp';

    return null;
  }

  void _removeSelectedImage() {
    if (_isPosting) return;
    setState(() {
      _selectedBytes = null;
      _selectedContentType = null;
    });
  }

  Future<void> _handlePostStory() async {
    final bytes = _selectedBytes;
    final contentType = _selectedContentType;
    if (bytes == null || contentType == null || _isPosting) return;

    FocusScope.of(context).unfocus();
    setState(() => _isPosting = true);

    try {
      final imageUrl = await _friendsService.uploadStoryImage(
        bytes: bytes,
        contentType: contentType,
      );
      await _friendsService.createImageStory(
        imageUrl: imageUrl,
        friendUids: widget.friendUids,
        caption: _captionController.text.trim(),
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Story posted for 24 hours.');
      Navigator.of(context).pop(true);
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not post story. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isPosting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final canPost = _selectedBytes != null && !_isPosting;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Create story'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.md,
                            AppSpacing.lg,
                            AppSpacing.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              StoryImagePickerCanvas(
                                imageBytes: _selectedBytes,
                                captionPreview: _captionController.text,
                                isBusy: _isPosting,
                                onPickTap: _pickImageFromGallery,
                                onRemoveTap: _removeSelectedImage,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              StoryCaptionInput(
                                controller: _captionController,
                                enabled: !_isPosting,
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.s12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.cardBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: palette.cardBorder),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.schedule_rounded,
                                      size: 18,
                                      color: palette.sectionLabel,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        'Visible to your friends for 24 hours. You can delete it anytime.',
                                        style: AppTextStyles.settingsSubtitle
                                            .copyWith(
                                              color: palette.sectionLabel,
                                              height: 1.35,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          AppSpacing.md,
                        ),
                        child: _isPosting
                            ? SizedBox(
                                width: double.infinity,
                                height: AppSpacing.buttonHeight,
                                child: ElevatedButton(
                                  onPressed: null,
                                  style: ElevatedButton.styleFrom(
                                    disabledBackgroundColor: palette.primary
                                        .withValues(alpha: 0.72),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.buttonRadius,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Text(
                                        'Posting story...',
                                        style: AppTextStyles.buttonLabel
                                            .copyWith(color: Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : AppPrimaryButton(
                                label: 'Post story',
                                trailingIcon: Icons.send_rounded,
                                onPressed: canPost ? _handlePostStory : null,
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
