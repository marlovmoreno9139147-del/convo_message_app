import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../../../shared/utils/app_snackbar.dart';
import '../../models/chat_message.dart';
import '../../models/chat_preference.dart';
import '../../screens/shared_media_screen.dart';
import '../../services/chat_service.dart';
import '../chat_date_separator.dart';
import 'chat_media_items.dart';

/// Compact "Media Sent" preview container showing a limited number of
/// attachments (Images: 3, Docs: 2, Links: 2) with a **View All** link opening
/// [SharedMediaScreen].
class ChatMediaSection extends StatefulWidget {
  const ChatMediaSection({
    super.key,
    required this.chatId,
    this.preference = ChatPreference.empty,
    this.limit = 150,
  });

  static const int maxPreviewImages = 3;
  static const int maxPreviewListItems = 2;

  final String chatId;
  final ChatPreference preference;
  final int limit;

  @override
  State<ChatMediaSection> createState() => _ChatMediaSectionState();
}

class _ChatMediaSectionState extends State<ChatMediaSection> {
  final ChatService _chatService = ChatService();
  late Stream<List<ChatMessage>> _messagesStream;
  SharedMediaKind _activeTab = SharedMediaKind.image;

  @override
  void initState() {
    super.initState();
    _messagesStream = _chatService.streamMessages(
      widget.chatId,
      limit: widget.limit,
    );
  }

  @override
  void didUpdateWidget(covariant ChatMediaSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chatId != widget.chatId || oldWidget.limit != widget.limit) {
      _messagesStream = _chatService.streamMessages(
        widget.chatId,
        limit: widget.limit,
      );
    }
  }

  void _openViewAll() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SharedMediaScreen(
          chatId: widget.chatId,
          preference: widget.preference,
          initialKind: _activeTab,
        ),
      ),
    );
  }

  Future<void> _copyUrl(String url, String kindLabel) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    AppSnackBar.showSuccess(context, '$kindLabel copied to clipboard.');
  }

  void _openImagePreview(SharedMediaItem item) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.90),
      builder: (dialogContext) => Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Image.network(
                item.url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  size: 56,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(dialogContext).top + 8,
            right: 12,
            child: IconButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required ConvoPalette palette,
    required SharedMediaKind kind,
    required String label,
    required IconData icon,
    required int count,
  }) {
    final isSelected = _activeTab == kind;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeTab = kind),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? palette.toggleActiveBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? palette.textPrimary : palette.sectionLabel,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  count > 0 ? '$label ($count)' : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.toggleLabel.copyWith(
                    fontSize: 11.5,
                    color: isSelected
                        ? palette.textPrimary
                        : palette.sectionLabel,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(ConvoPalette palette, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 20,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: palette.textMuted),
          const SizedBox(width: 8),
          Text(
            text,
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagesTab(ConvoPalette palette, List<SharedMediaItem> items) {
    if (items.isEmpty) {
      return _buildEmpty(
        palette,
        Icons.photo_library_outlined,
        'No images shared yet',
      );
    }

    const maxCount = ChatMediaSection.maxPreviewImages;
    final visible = items.take(maxCount).toList();
    final extraCount = items.length - visible.length;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s12),
      itemCount: visible.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
      ),
      itemBuilder: (context, index) {
        final item = visible[index];
        final showMoreOverlay = extraCount > 0 && index == visible.length - 1;

        return GestureDetector(
          onTap: showMoreOverlay ? _openViewAll : () => _openImagePreview(item),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: palette.searchFill,
                  child: Image.network(
                    item.url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.broken_image_outlined,
                      size: 22,
                      color: palette.textMuted,
                    ),
                  ),
                ),
                if (showMoreOverlay)
                  ColoredBox(
                    color: Colors.black.withValues(alpha: 0.56),
                    child: Center(
                      child: Text(
                        '+$extraCount',
                        style: AppTextStyles.chatTitle.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildListTab({
    required ConvoPalette palette,
    required List<SharedMediaItem> items,
    required IconData emptyIcon,
    required String emptyText,
    required IconData rowIcon,
    required Color badgeColor,
    required String copyLabel,
  }) {
    if (items.isEmpty) {
      return _buildEmpty(palette, emptyIcon, emptyText);
    }

    final visible = items.take(ChatMediaSection.maxPreviewListItems).toList();
    final extraCount = items.length - visible.length;

    return Column(
      children: [
        for (int i = 0; i < visible.length; i++) ...[
          InkWell(
            onTap: () => _copyUrl(visible[i].url, copyLabel),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 11,
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(
                        alpha: context.isDarkMode ? 0.16 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(rowIcon, size: 19, color: badgeColor),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visible[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.settingsTitle.copyWith(
                            fontSize: 14,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          visible[i].createdAt != null
                              ? '${visible[i].subtitle} · ${formatChatDateLabel(visible[i].createdAt)}'
                              : visible[i].subtitle,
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
                  Icon(Icons.copy_rounded, size: 16, color: palette.chevron),
                ],
              ),
            ),
          ),
          if (i < visible.length - 1 || extraCount > 0)
            Divider(height: 1, thickness: 1, color: palette.cardDivider),
        ],
        if (extraCount > 0)
          InkWell(
            onTap: _openViewAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Center(
                child: Text(
                  'View $extraCount more',
                  style: AppTextStyles.toggleLabel.copyWith(
                    color: palette.link,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSpacing.cardRadius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 2, bottom: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'MEDIA SENT',
                  style: AppTextStyles.sectionHeader.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
              ),
              InkWell(
                onTap: _openViewAll,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View all',
                        style: AppTextStyles.toggleLabel.copyWith(
                          fontSize: 12,
                          color: palette.link,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: palette.link,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: radius,
            border: Border.all(color: palette.cardBorder, width: 1),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              color: Colors.transparent,
              child: StreamBuilder<List<ChatMessage>>(
                stream: _messagesStream,
                builder: (context, snapshot) {
                  final visibleMessages =
                      (snapshot.data ?? const <ChatMessage>[])
                          .where(
                            (msg) => widget.preference.isMessageVisible(
                              msg.createdAt,
                            ),
                          )
                          .toList();
                  final media = SharedMediaCollection.fromMessages(
                    visibleMessages,
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: palette.toggleTrackBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              _buildTabButton(
                                palette: palette,
                                kind: SharedMediaKind.image,
                                label: 'Images',
                                icon: Icons.image_outlined,
                                count: media.images.length,
                              ),
                              _buildTabButton(
                                palette: palette,
                                kind: SharedMediaKind.document,
                                label: 'Docs',
                                icon: Icons.description_outlined,
                                count: media.documents.length,
                              ),
                              _buildTabButton(
                                palette: palette,
                                kind: SharedMediaKind.link,
                                label: 'Links',
                                icon: Icons.link_rounded,
                                count: media.links.length,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: palette.cardDivider,
                      ),
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.primary,
                              ),
                            ),
                          ),
                        )
                      else
                        switch (_activeTab) {
                          SharedMediaKind.image => _buildImagesTab(
                            palette,
                            media.images,
                          ),
                          SharedMediaKind.document => _buildListTab(
                            palette: palette,
                            items: media.documents,
                            emptyIcon: Icons.description_outlined,
                            emptyText: 'No documents shared yet',
                            rowIcon: Icons.insert_drive_file_outlined,
                            badgeColor: const Color(0xFFF59E0B),
                            copyLabel: 'Document link',
                          ),
                          SharedMediaKind.link => _buildListTab(
                            palette: palette,
                            items: media.links,
                            emptyIcon: Icons.link_off_rounded,
                            emptyText: 'No links shared yet',
                            rowIcon: Icons.link_rounded,
                            badgeColor: palette.primary,
                            copyLabel: 'Link',
                          ),
                        },
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
