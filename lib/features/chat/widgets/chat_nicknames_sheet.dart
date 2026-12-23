import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/widgets/edit_profile_text_field.dart';
import '../models/chat_theme_option.dart';
import '../models/chat_thread.dart';
import '../services/chat_service.dart';

typedef SaveNicknameCallback = Future<void> Function(
  String targetUid,
  String nickname,
);

class ChatNicknamesSheet extends StatefulWidget {
  const ChatNicknamesSheet({
    super.key,
    required this.chatId,
    required this.peer,
    required this.currentUid,
    required this.currentUserName,
    this.currentUserPhotoUrl,
    required this.onSaveNickname,
  });

  final String chatId;
  final UserProfile peer;
  final String currentUid;
  final String currentUserName;
  final String? currentUserPhotoUrl;
  final SaveNicknameCallback onSaveNickname;

  static Future<void> show(
    BuildContext context, {
    required String chatId,
    required UserProfile peer,
    required String currentUid,
    required String currentUserName,
    String? currentUserPhotoUrl,
    required SaveNicknameCallback onSaveNickname,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (_) => ChatNicknamesSheet(
        chatId: chatId,
        peer: peer,
        currentUid: currentUid,
        currentUserName: currentUserName,
        currentUserPhotoUrl: currentUserPhotoUrl,
        onSaveNickname: onSaveNickname,
      ),
    );
  }

  @override
  State<ChatNicknamesSheet> createState() => _ChatNicknamesSheetState();
}

class _ChatNicknamesSheetState extends State<ChatNicknamesSheet> {
  final ChatService _chatService = ChatService();
  late final Stream<ChatThread?> _threadStream;

  @override
  void initState() {
    super.initState();
    _threadStream = _chatService.streamChatThread(widget.chatId);
  }

  Future<void> _openEditor({
    required _NicknameEntry entry,
    required ChatThemeOption theme,
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _EditNicknameDialog(entry: entry, theme: theme),
    );
    if (result == null || !mounted) return;

    try {
      await widget.onSaveNickname(entry.uid, result);
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        result.isEmpty ? 'Nickname removed.' : 'Nickname updated to "$result".',
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update nickname.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: StreamBuilder<ChatThread?>(
            stream: _threadStream,
            builder: (context, snapshot) {
              final thread = snapshot.data;
              final theme = thread?.theme ?? ChatThemeOption.defaultTheme;

              final entries = [
                _NicknameEntry(
                  uid: widget.peer.uid,
                  realName: widget.peer.displayName,
                  photoUrl: widget.peer.hasPhoto ? widget.peer.photoUrl : null,
                  currentNickname: thread?.nicknameFor(widget.peer.uid),
                  isMe: false,
                ),
                _NicknameEntry(
                  uid: widget.currentUid,
                  realName: widget.currentUserName,
                  photoUrl: widget.currentUserPhotoUrl,
                  currentNickname: thread?.nicknameFor(widget.currentUid),
                  isMe: true,
                ),
              ];

              return Padding(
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
                      'Nicknames',
                      style: AppTextStyles.settingsTitle.copyWith(
                        color: palette.textPrimary,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Visible only inside this conversation.',
                      style: AppTextStyles.settingsSubtitle.copyWith(
                        color: palette.sectionLabel,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadius,
                        ),
                        border: Border.all(color: palette.cardBorder),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadius,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: Column(
                            children: [
                              for (int i = 0; i < entries.length; i++) ...[
                                _NicknameRow(
                                  entry: entries[i],
                                  onTap: () => _openEditor(
                                    entry: entries[i],
                                    theme: theme,
                                  ),
                                ),
                                if (i < entries.length - 1)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: palette.cardDivider,
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Done',
                          style: AppTextStyles.toggleLabel.copyWith(
                            color: theme.resolveForeground(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NicknameEntry {
  const _NicknameEntry({
    required this.uid,
    required this.realName,
    this.photoUrl,
    this.currentNickname,
    required this.isMe,
  });

  final String uid;
  final String realName;
  final String? photoUrl;
  final String? currentNickname;
  final bool isMe;

  String get displayLabel => currentNickname ?? realName;
}

class _NicknameRow extends StatelessWidget {
  const _NicknameRow({required this.entry, required this.onTap});

  final _NicknameEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasNickname = entry.currentNickname != null;
    final subtitle = hasNickname
        ? (entry.isMe ? 'You · ${entry.realName}' : entry.realName)
        : (entry.isMe ? 'You · Set nickname' : 'Set nickname');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        child: Row(
          children: [
            AppAvatar(size: 42, imageUrl: entry.photoUrl),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingsSubtitle.copyWith(
                      color: palette.sectionLabel,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(Icons.edit_outlined, size: 19, color: palette.chevron),
          ],
        ),
      ),
    );
  }
}

class _EditNicknameDialog extends StatefulWidget {
  const _EditNicknameDialog({required this.entry, required this.theme});

  final _NicknameEntry entry;
  final ChatThemeOption theme;

  @override
  State<_EditNicknameDialog> createState() => _EditNicknameDialogState();
}

class _EditNicknameDialogState extends State<_EditNicknameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.entry.currentNickname ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _hasChanged =>
      _controller.text.trim() != (widget.entry.currentNickname ?? '');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasExisting = widget.entry.currentNickname != null;
    final title = widget.entry.isMe
        ? 'Your nickname'
        : 'Nickname for ${widget.entry.realName}';

    return AlertDialog(
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(color: palette.cardBorder),
      ),
      title: Text(
        title,
        style: AppTextStyles.settingsTitle.copyWith(color: palette.textPrimary),
      ),
      content: EditProfileTextField(
        label: 'Nickname',
        controller: _controller,
        hintText: widget.entry.realName,
        maxLength: ChatService.maxNicknameLength,
        showCounter: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        if (hasExisting)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: Text(
              'Remove',
              style: AppTextStyles.toggleLabel.copyWith(
                color: palette.dangerText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTextStyles.toggleLabel.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: _hasChanged
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
          child: Text(
            'Save',
            style: AppTextStyles.toggleLabel.copyWith(
              color: _hasChanged
                  ? widget.theme.resolveForeground(context)
                  : palette.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
