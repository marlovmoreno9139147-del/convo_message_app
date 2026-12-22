import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/services/auth_service.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../utils/profile_validators.dart';
import '../widgets/discard_changes_dialog.dart';
import '../widgets/edit_profile_avatar_section.dart';
import '../widgets/edit_profile_text_field.dart';
import '../widgets/photo_options_sheet.dart';
import '../widgets/username_status_indicator.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    this.initialProfile,
    this.openPhotoSheetOnStart = false,
  });

  final UserProfile? initialProfile;
  final bool openPhotoSheetOnStart;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  User? _currentUser;
  String _originalDisplayName = '';
  String _originalUsername = '';
  String _originalBio = '';
  String _originalPhotoUrl = '';
  String _email = '';

  Uint8List? _pendingPhotoBytes;
  String? _pendingPhotoContentType;
  bool _removePhotoRequested = false;

  bool _isBootstrapping = false;
  bool _isSaving = false;
  bool _nameTouched = false;

  Timer? _usernameDebounce;
  int _usernameCheckSeq = 0;
  UsernameStatus _usernameStatus = UsernameStatus.idle;
  String? _usernameStatusMessage;

  static final TextInputFormatter _lowerCaseFormatter =
      TextInputFormatter.withFunction(
        (oldValue, newValue) =>
            newValue.copyWith(text: newValue.text.toLowerCase()),
      );

  @override
  void initState() {
    super.initState();
    _currentUser = _authService.currentUser;
    _email = _currentUser?.email ?? '';

    final initial = widget.initialProfile;
    if (initial != null) {
      _applyProfile(initial);
    } else {
      _loadProfile();
    }

    if (widget.openPhotoSheetOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isBootstrapping) {
          _handleAvatarAction();
        }
      });
    }
  }

  @override
  void dispose() {
    _usernameDebounce?.cancel();
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _applyProfile(UserProfile profile) {
    _originalDisplayName = profile.displayName;
    _originalUsername = profile.username.toLowerCase();
    _originalBio = profile.bio;
    _originalPhotoUrl = profile.photoUrl;
    if (profile.email.isNotEmpty) {
      _email = profile.email;
    }

    _nameController.text = _originalDisplayName;
    _usernameController.text = _originalUsername;
    _bioController.text = _originalBio;
  }

  Future<void> _loadProfile() async {
    final user = _currentUser;
    if (user == null) return;

    setState(() => _isBootstrapping = true);
    try {
      final fetched =
          await _profileService.fetchProfile(user.uid) ??
          await _profileService.ensureUserProfile(user);
      if (!mounted) return;
      setState(() {
        _applyProfile(fetched);
        _isBootstrapping = false;
      });
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      setState(() => _isBootstrapping = false);
      AppSnackBar.showError(context, e.message);
    } catch (e, stackTrace) {
      debugPrint('Load profile error: $e\n$stackTrace');
      if (!mounted) return;
      setState(() => _isBootstrapping = false);
      AppSnackBar.showError(context, 'Could not load your profile details.');
    }
  }

  bool get _hasActivePhoto {
    if (_pendingPhotoBytes != null) return true;
    if (_removePhotoRequested) return false;
    return _originalPhotoUrl.trim().isNotEmpty;
  }

  String? get _activePhotoUrl {
    if (_pendingPhotoBytes != null || _removePhotoRequested) return null;
    return _originalPhotoUrl.trim().isNotEmpty ? _originalPhotoUrl : null;
  }

  bool get _hasTextChanges {
    final currentName = _nameController.text.trim();
    final currentUsername = ProfileValidators.normalizeUsername(
      _usernameController.text,
    );
    final currentBio = _bioController.text.trim();

    return currentName != _originalDisplayName ||
        currentUsername != _originalUsername ||
        currentBio != _originalBio;
  }

  bool get _hasPhotoChanges =>
      _pendingPhotoBytes != null ||
      (_removePhotoRequested && _originalPhotoUrl.trim().isNotEmpty);

  bool get _hasChanges => _hasTextChanges || _hasPhotoChanges;

  String? get _nameError => _nameTouched
      ? ProfileValidators.validateDisplayName(_nameController.text)
      : null;

  bool get _canSave {
    if (_isBootstrapping || _isSaving || !_hasChanges) return false;

    final nameValid =
        ProfileValidators.validateDisplayName(_nameController.text) == null;
    final usernameValid =
        ProfileValidators.validateUsername(_usernameController.text) == null;
    final bioValid = ProfileValidators.validateBio(_bioController.text) == null;

    final usernameBlocking =
        _usernameStatus == UsernameStatus.checking ||
        _usernameStatus == UsernameStatus.taken ||
        _usernameStatus == UsernameStatus.invalid;

    return nameValid && usernameValid && bioValid && !usernameBlocking;
  }

  void _handleUsernameChanged(String rawValue) {
    final normalized = ProfileValidators.normalizeUsername(rawValue);
    _usernameDebounce?.cancel();
    final checkId = ++_usernameCheckSeq;

    if (normalized == _originalUsername) {
      setState(() {
        _usernameStatus = UsernameStatus.idle;
        _usernameStatusMessage = null;
      });
      return;
    }

    final formatError = ProfileValidators.validateUsername(normalized);
    if (formatError != null) {
      setState(() {
        _usernameStatus = UsernameStatus.invalid;
        _usernameStatusMessage = formatError;
      });
      return;
    }

    setState(() {
      _usernameStatus = UsernameStatus.checking;
      _usernameStatusMessage = 'Checking availability...';
    });

    _usernameDebounce = Timer(const Duration(milliseconds: 450), () async {
      final uid = _currentUser?.uid;
      if (!mounted || checkId != _usernameCheckSeq || uid == null) return;

      try {
        final available = await _profileService.isUsernameAvailable(
          normalized,
          currentUid: uid,
        );
        if (!mounted || checkId != _usernameCheckSeq) return;

        setState(() {
          if (available) {
            _usernameStatus = UsernameStatus.available;
            _usernameStatusMessage = '@$normalized is available';
          } else {
            _usernameStatus = UsernameStatus.taken;
            _usernameStatusMessage = 'That username is already taken.';
          }
        });
      } on ProfileFailure catch (e) {
        if (!mounted || checkId != _usernameCheckSeq) return;
        setState(() {
          _usernameStatus = UsernameStatus.error;
          _usernameStatusMessage = e.message;
        });
      }
    });
  }

  Future<void> _handleAvatarAction() async {
    if (_isSaving) return;

    if (!_hasActivePhoto) {
      await _pickFromGallery();
      return;
    }

    final option = await PhotoOptionsSheet.show(
      context,
      hasCurrentPhoto: _hasActivePhoto,
    );
    if (!mounted || option == null) return;

    switch (option) {
      case PhotoOption.gallery:
        await _pickFromGallery();
      case PhotoOption.remove:
        _markPhotoForRemoval();
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        AppSnackBar.showError(context, 'Selected image is empty.');
        return;
      }
      if (bytes.length > ProfileService.maxPhotoBytes) {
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
        _pendingPhotoBytes = bytes;
        _pendingPhotoContentType = contentType;
        _removePhotoRequested = false;
      });
    } on MissingPluginException catch (e) {
      debugPrint('Image picker plugin not registered: $e');
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        'Photo picker is not ready. Stop the app and run a full rebuild.',
      );
    } on PlatformException catch (e) {
      debugPrint('Image picker PlatformException (${e.code}):${e.message}');
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        'Could not open your photo gallery (${e.code}).',
      );
    } catch (e, stackTrace) {
      debugPrint('Image pick error: $e\n$stackTrace');
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        'Failed to read selected image (${e.runtimeType}).',
      );
    }
  }

  void _markPhotoForRemoval() {
    setState(() {
      _pendingPhotoBytes = null;
      _pendingPhotoContentType = null;
      _removePhotoRequested = _originalPhotoUrl.trim().isNotEmpty;
    });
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

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();
    setState(() => _nameTouched = true);

    if (!_canSave) return;

    final cleanName = _nameController.text.trim();
    final cleanUsername = ProfileValidators.normalizeUsername(
      _usernameController.text,
    );
    final cleanBio = _bioController.text.trim();

    setState(() => _isSaving = true);
    try {
      // 1. Upload or remove photo first and clear local pending state on success
      //    so retrying a failed text update never re-uploads the same file.
      if (_pendingPhotoBytes != null && _pendingPhotoContentType != null) {
        final uploadedUrl = await _profileService.uploadProfilePhoto(
          bytes: _pendingPhotoBytes!,
          contentType: _pendingPhotoContentType!,
        );
        _originalPhotoUrl = uploadedUrl;
        _pendingPhotoBytes = null;
        _pendingPhotoContentType = null;
        _removePhotoRequested = false;
      } else if (_removePhotoRequested && _originalPhotoUrl.trim().isNotEmpty) {
        await _profileService.removeProfilePhoto();
        _originalPhotoUrl = '';
        _removePhotoRequested = false;
      }

      // 2. Commit name, username transaction, and bio to Firestore + Auth.
      if (_hasTextChanges) {
        await _profileService.updateProfile(
          displayName: cleanName,
          username: cleanUsername,
          bio: cleanBio,
        );
        _originalDisplayName = cleanName;
        _originalUsername = cleanUsername;
        _originalBio = cleanBio;
      }

      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Profile updated.');
      Navigator.of(context).pop(true);
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      if (e.message.toLowerCase().contains('already taken')) {
        setState(() {
          _usernameStatus = UsernameStatus.taken;
          _usernameStatusMessage = e.message;
        });
      }
      AppSnackBar.showError(context, e.message);
    } catch (e, stackTrace) {
      debugPrint('Save profile error: $e\n$stackTrace');
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not save profile changes.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDiscardAndPop() async {
    final discard = await DiscardChangesDialog.show(context);
    if (!discard || !mounted) return;
    Navigator.of(context).pop();
  }

  void _handleBackTap() {
    if (_isSaving) return;
    if (!_hasChanges) {
      Navigator.of(context).pop();
      return;
    }
    _confirmDiscardAndPop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return PopScope(
      canPop: !_hasChanges && !_isSaving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _isSaving) return;
        await _confirmDiscardAndPop();
      },
      child: Scaffold(
        backgroundColor: palette.background,
        body: Column(
          children: [
            AppTopBar(title: 'Edit profile', onBack: _handleBackTap),
            Expanded(
              child: SafeArea(
                top: false,
                child: _isBootstrapping
                    ? Center(
                        child: CircularProgressIndicator(
                          color: palette.primary,
                        ),
                      )
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.xl,
                              AppSpacing.lg,
                              AppSpacing.lg,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                EditProfileAvatarSection(
                                  hasPhoto: _hasActivePhoto,
                                  imageUrl: _activePhotoUrl,
                                  previewBytes: _pendingPhotoBytes,
                                  isDisabled: _isSaving,
                                  onChangePhoto: _handleAvatarAction,
                                  onRemovePhoto: _markPhotoForRemoval,
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                EditProfileTextField(
                                  label: 'Name',
                                  controller: _nameController,
                                  hintText: 'Your display name',
                                  maxLength:
                                      ProfileValidators.maxDisplayNameLength,
                                  showCounter: true,
                                  enabled: !_isSaving,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  errorText: _nameError,
                                  onChanged: (_) =>
                                      setState(() => _nameTouched = true),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                EditProfileTextField(
                                  label: 'Username',
                                  controller: _usernameController,
                                  hintText: 'your.username',
                                  prefixText: '@',
                                  maxLength:
                                      ProfileValidators.maxUsernameLength,
                                  showCounter: true,
                                  enabled: !_isSaving,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  textInputAction: TextInputAction.next,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[a-zA-Z0-9._]'),
                                    ),
                                    _lowerCaseFormatter,
                                  ],
                                  onChanged: _handleUsernameChanged,
                                ),
                                UsernameStatusIndicator(
                                  status: _usernameStatus,
                                  message: _usernameStatusMessage,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                EditProfileTextField(
                                  label: 'Bio',
                                  controller: _bioController,
                                  hintText: 'Tell people a little about you',
                                  maxLength: ProfileValidators.maxBioLength,
                                  maxLines: 4,
                                  minLines: 3,
                                  showCounter: true,
                                  enabled: !_isSaving,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  keyboardType: TextInputType.multiline,
                                  onChanged: (_) => setState(() {}),
                                ),
                                if (_email.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.lg),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 2,
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: Text(
                                      'EMAIL',
                                      style: AppTextStyles.sectionHeader
                                          .copyWith(
                                            color: palette.sectionLabel,
                                          ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.cardBg,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.inputRadius,
                                      ),
                                      border: Border.all(
                                        color: palette.cardDivider,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _email,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles
                                                .settingsSubtitle
                                                .copyWith(
                                                  color: palette.sectionLabel,
                                                  fontSize: 14,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Icon(
                                          Icons.lock_outline_rounded,
                                          size: 16,
                                          color: palette.textMuted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.xl),
                                AppPrimaryButton(
                                  label: _isSaving
                                      ? 'Saving...'
                                      : 'Save Changes',
                                  onPressed: _canSave ? _handleSave : null,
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
