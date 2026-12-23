import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_filter_chip.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../profile/models/user_profile.dart';
import '../models/chat_message.dart';
import '../models/chat_preference.dart';
import '../models/chat_theme_option.dart';
import '../services/chat_service.dart';
import '../widgets/chat_date_separator.dart';
import '../widgets/new_chat_status_view.dart';

enum _SenderFilter { all, mine, peer }

/// Full-frame in-conversation message search screen.
///
/// Filters visible messages client-side while honoring `ChatPreference.hiddenAt`
/// so messages hidden via `hideChatForMe` are never exposed in search results.
class ChatSearchScreen extends StatefulWidget {
  const ChatSearchScreen({
    super.key,
    required this.chatId,
    required this.peer,
    this.peerDisplayName,
    this.theme = ChatThemeOption.defaultTheme,
    this.searchLimit = 200,
    this.onMessageTap,
  });

  final String chatId;
  final UserProfile peer;
  final String? peerDisplayName;
  final ChatThemeOption theme;
  final int searchLimit;

  /// Optional callback for future jump-to-message integration in `ChatRoomScreen`.
  /// When omitted, tapping a result opens a full-message sheet with copy support.
  final ValueChanged<ChatMessage>? onMessageTap;

  @override
  State<ChatSearchScreen> createState() => _ChatSearchScreenState();
}

class _ChatSearchScreenState extends State<ChatSearchScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _searchController = TextEditingController();

  late final String? _currentUid;
  late final Stream<ChatPreference> _chatPrefStream;
  late final Stream<List<ChatMessage>> _messagesStream;

  Timer? _debounce;
  String _rawQuery = '';
  String _activeQuery = '';
  _SenderFilter _senderFilter = _SenderFilter.all;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _chatPrefStream = _chatService.streamChatPreference(widget.chatId);
    _messagesStream = _chatService.streamMessages(
      widget.chatId,
      limit: widget.searchLimit,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String get _effectivePeerName =>
      (widget.peerDisplayName?.trim().isNotEmpty == true)
      ? widget.peerDisplayName!.trim()
      : widget.peer.displayName;

  String get _peerFirstName {
    final trimmed = _effectivePeerName.trim();
    if (trimmed.isEmpty) return 'Them';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  void _handleQueryChanged(String value) {
    _debounce?.cancel();
    setState(() => _rawQuery = value);

    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() => _activeQuery = '');
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      setState(() => _activeQuery = trimmed);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _rawQuery = '';
      _activeQuery = '';
    });
  }

  List<ChatMessage> _filterMessages(List<ChatMessage> visibleMessages) {
    final normalizedQuery = _activeQuery.toLowerCase();
    if (normalizedQuery.isEmpty) return const <ChatMessage>[];

    return visibleMessages.where((msg) {
      final isMine = _currentUid != null && msg.senderId == _currentUid;
      final matchesSender = switch (_senderFilter) {
        _SenderFilter.all => true,
        _SenderFilter.mine => isMine,
        _SenderFilter.peer => !isMine,
      };
      if (!matchesSender) return false;
      return msg.text.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  void _handleResultTap(ChatMessage message, bool isMine) {
    if (widget.onMessageTap != null) {
      widget.onMessageTap!(message);
      return;
    }
    _showMessageSheet(message, isMine);
  }

  void _showMessageSheet(ChatMessage message, bool isMine) {
    final palette = context.palette;
    final copyColor = widget.theme.resolveForeground(context);
    final senderLabel = isMine ? 'You' : _effectivePeerName;
    final timeLabel =
        '${formatChatDateLabel(message.createdAt)} · ${formatMessageTime(message.createdAt)}';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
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
                senderLabel,
                style: AppTextStyles.settingsTitle.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                timeLabel,
                style: AppTextStyles.captionMuted.copyWith(
                  color: palette.sectionLabel,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: palette.inputFill,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.cardRadius,
                      ),
                      border: Border.all(color: palette.cardDivider),
                    ),
                    child: SelectableText(
                      message.text,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: palette.textPrimary,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(
                      'Close',
                      style: AppTextStyles.toggleLabel.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: message.text),
                      );
                      if (!sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      if (!mounted) return;
                      AppSnackBar.showSuccess(
                        context,
                        'Message copied to clipboard.',
                      );
                    },
                    icon: Icon(Icons.copy_rounded, size: 16, color: copyColor),
                    label: Text(
                      'Copy',
                      style: AppTextStyles.toggleLabel.copyWith(
                        color: copyColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultsBody(ConvoPalette palette) {
    final accent = widget.theme.resolveAccent(palette);

    return StreamBuilder<ChatPreference>(
      stream: _chatPrefStream,
      builder: (context, prefSnapshot) {
        if (prefSnapshot.connectionState == ConnectionState.waiting &&
            !prefSnapshot.hasData) {
          return Center(child: CircularProgressIndicator(color: accent));
        }

        final preference = prefSnapshot.data ?? ChatPreference.empty;

        return StreamBuilder<List<ChatMessage>>(
          stream: _messagesStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return Center(child: CircularProgressIndicator(color: accent));
            }

            if (snapshot.hasError) {
              return const NewChatStatusView(
                icon: Icons.cloud_off_rounded,
                title: 'Unable to search messages',
                subtitle: 'Check your connection and try again.',
              );
            }

            final allMessages = snapshot.data ?? const <ChatMessage>[];
            final visibleMessages = allMessages
                .where((msg) => preference.isMessageVisible(msg.createdAt))
                .toList();

            if (_activeQuery.isEmpty) {
              return NewChatStatusView(
                icon: Icons.search_rounded,
                title: 'Search messages',
                subtitle:
                    'Find text sent in your conversation with $_effectivePeerName.',
              );
            }

            final results = _filterMessages(visibleMessages);
            final reachedLimit = allMessages.length >= widget.searchLimit;

            if (results.isEmpty) {
              return NewChatStatusView(
                icon: Icons.search_off_rounded,
                title: 'No results for "$_activeQuery"',
                subtitle: _senderFilter == _SenderFilter.all
                    ? (reachedLimit
                          ? 'No match in the most recent ${widget.searchLimit} messages.'
                          : 'Try a different keyword or spelling.')
                    : 'No match found for the selected sender filter.',
                actionLabel: _senderFilter == _SenderFilter.all
                    ? null
                    : 'Show all',
                onAction: _senderFilter == _SenderFilter.all
                    ? null
                    : () => setState(() => _senderFilter = _SenderFilter.all),
              );
            }

            final matchLabel = results.length == 1
                ? '1 RESULT'
                : '${results.length} RESULTS';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Text(
                        matchLabel,
                        style: AppTextStyles.sectionHeader.copyWith(
                          color: palette.sectionLabel,
                        ),
                      ),
                      if (reachedLimit) ...[
                        const Spacer(),
                        Text(
                          'Last ${widget.searchLimit} messages',
                          style: AppTextStyles.captionMuted.copyWith(
                            color: palette.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 1,
                      indent: AppSpacing.lg + 40 + AppSpacing.s12,
                      endIndent: AppSpacing.lg,
                      color: palette.cardDivider,
                    ),
                    itemBuilder: (context, index) {
                      final msg = results[index];
                      final isMine =
                          _currentUid != null && msg.senderId == _currentUid;
                      return _SearchResultTile(
                        key: ValueKey(msg.id),
                        message: msg,
                        query: _activeQuery,
                        isMine: isMine,
                        peer: widget.peer,
                        peerDisplayName: _effectivePeerName,
                        theme: widget.theme,
                        onTap: () => _handleResultTap(msg, isMine),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Search'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.s12,
                        ),
                        child: AppSearchBar(
                          controller: _searchController,
                          hintText: 'Search in conversation',
                          trailingIcon: _rawQuery.isNotEmpty
                              ? Icons.close_rounded
                              : null,
                          trailingTooltip: 'Clear search',
                          onChanged: _handleQueryChanged,
                          onTrailingTap: _clearSearch,
                        ),
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Row(
                          children: [
                            AppFilterChip(
                              label: 'All',
                              isSelected: _senderFilter == _SenderFilter.all,
                              onTap: () => setState(
                                () => _senderFilter = _SenderFilter.all,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppFilterChip(
                              label: 'You',
                              isSelected: _senderFilter == _SenderFilter.mine,
                              onTap: () => setState(
                                () => _senderFilter = _SenderFilter.mine,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppFilterChip(
                              label: _peerFirstName,
                              isSelected: _senderFilter == _SenderFilter.peer,
                              onTap: () => setState(
                                () => _senderFilter = _SenderFilter.peer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(child: _buildResultsBody(palette)),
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

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({
    super.key,
    required this.message,
    required this.query,
    required this.isMine,
    required this.peer,
    required this.peerDisplayName,
    required this.theme,
    required this.onTap,
  });

  final ChatMessage message;
  final String query;
  final bool isMine;
  final UserProfile peer;
  final String peerDisplayName;
  final ChatThemeOption theme;
  final VoidCallback onTap;

  List<TextSpan> _buildHighlightedSpans(ConvoPalette palette) {
    final fullText = message.text;
    final lowerText = fullText.toLowerCase();
    final lowerQuery = query.toLowerCase();

    final baseStyle = AppTextStyles.bodyMedium.copyWith(
      color: palette.textSecondary,
      fontSize: 13.5,
      height: 1.38,
    );
    final highlightStyle = baseStyle.copyWith(
      color: palette.textPrimary,
      fontWeight: FontWeight.w700,
      backgroundColor: theme.resolveAccent(palette).withValues(alpha: 0.24),
    );

    if (lowerQuery.isEmpty) {
      return [TextSpan(text: fullText, style: baseStyle)];
    }

    final firstMatch = lowerText.indexOf(lowerQuery);
    if (firstMatch == -1) {
      return [TextSpan(text: fullText, style: baseStyle)];
    }

    // Trim long leading text so the first keyword match stays visible.
    final int windowStart = firstMatch > 48 ? firstMatch - 28 : 0;
    final displayText = windowStart > 0
        ? '…${fullText.substring(windowStart)}'
        : fullText;
    final lowerDisplay = displayText.toLowerCase();

    final spans = <TextSpan>[];
    int cursor = 0;

    while (cursor < displayText.length) {
      final matchIndex = lowerDisplay.indexOf(lowerQuery, cursor);
      if (matchIndex == -1 || matchIndex >= displayText.length) {
        spans.add(
          TextSpan(text: displayText.substring(cursor), style: baseStyle),
        );
        break;
      }

      if (matchIndex > cursor) {
        spans.add(
          TextSpan(
            text: displayText.substring(cursor, matchIndex),
            style: baseStyle,
          ),
        );
      }

      final matchEnd = (matchIndex + lowerQuery.length).clamp(
        matchIndex,
        displayText.length,
      );
      spans.add(
        TextSpan(
          text: displayText.substring(matchIndex, matchEnd),
          style: highlightStyle,
        ),
      );
      cursor = matchEnd;
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = theme.resolveAccent(palette);
    final accentFg = theme.resolveForeground(context);
    final senderLabel = isMine ? 'You' : peerDisplayName;
    final timeLabel =
        '${formatChatDateLabel(message.createdAt)} · ${formatMessageTime(message.createdAt)}';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMine)
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.16),
                ),
                child: Icon(Icons.person_rounded, size: 20, color: accentFg),
              )
            else
              AppAvatar(
                size: 40,
                imageUrl: peer.hasPhoto ? peer.photoUrl : null,
              ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          senderLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.settingsTitle.copyWith(
                            fontSize: 14.5,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        timeLabel,
                        style: AppTextStyles.captionMuted.copyWith(
                          color: palette.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(children: _buildHighlightedSpans(palette)),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
