import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../models/chat_message.dart';
import '../models/chat_preference.dart';
import '../services/chat_service.dart';
import '../widgets/chat_date_separator.dart';
import '../widgets/media/chat_media_items.dart';

/// Full-screen browser showing every image, document, and link shared in a
/// 1:1 or group conversation.
class SharedMediaScreen extends StatefulWidget {
  const SharedMediaScreen({
    super.key,
    required this.chatId,
    this.preference = ChatPreference.empty,
    this.initialKind = SharedMediaKind.image,
    this.limit = 500,
  });

  final String chatId;
  final ChatPreference preference;
  final SharedMediaKind initialKind;
  final int limit;

  @override
  State<SharedMediaScreen> createState() => _SharedMediaScreenState();
}

class _SharedMediaScreenState extends State<SharedMediaScreen> {
  final ChatService _chatService = ChatService();
  late Stream<List<ChatMessage>> _messagesStream;
  late SharedMediaKind _activeKind;

  @override
  void initState() {
    super.initState();
    _activeKind = widget.initialKind;
    _messagesStream = _chatService.streamMessages(
      widget.chatId,
      limit: widget.limit,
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
      barrierColor: Colors.black.withValues(alpha: 0.92),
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
    final isSelected = _activeKind == kind;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeKind = kind),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? palette.toggleActiveBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? palette.textPrimary : palette.sectionLabel,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  count > 0 ? '$label ($count)' : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.toggleLabel.copyWith(
                    fontSize: 12.5,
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

  Widget _buildEmpty(
    ConvoPalette palette,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: palette.cardBorder),
              ),
              child: Icon(icon, size: 28, color: palette.textMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: AppTextStyles.emptyTitle.copyWith(
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.emptySubtitle.copyWith(
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagesGrid(ConvoPalette palette, List<SharedMediaItem> items) {
    if (items.isEmpty) {
      return _buildEmpty(
        palette,
        Icons.photo_library_outlined,
        'No images yet',
        'Photos shared in this conversation will appear here.',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return GestureDetector(
          onTap: () => _openImagePreview(item),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColoredBox(
              color: palette.searchFill,
              child: Image.network(
                item.url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.broken_image_outlined,
                  size: 26,
                  color: palette.textMuted,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildListView({
    required ConvoPalette palette,
    required List<SharedMediaItem> items,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySubtitle,
    required IconData rowIcon,
    required Color badgeColor,
    required String copyLabel,
  }) {
    if (items.isEmpty) {
      return _buildEmpty(palette, emptyIcon, emptyTitle, emptySubtitle);
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        thickness: 1,
        color: palette.cardDivider,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return InkWell(
          onTap: () => _copyUrl(item.url, copyLabel),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(
                      alpha: context.isDarkMode ? 0.16 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(rowIcon, size: 20, color: badgeColor),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.settingsTitle.copyWith(
                          fontSize: 14.5,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.createdAt != null
                            ? '${item.subtitle} · ${formatChatDateLabel(item.createdAt)}'
                            : item.subtitle,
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
                Icon(Icons.copy_rounded, size: 17, color: palette.chevron),
              ],
            ),
          ),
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
          const AppTopBar(title: 'Shared media'),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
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
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.md,
                            AppSpacing.lg,
                            AppSpacing.xs,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: palette.toggleTrackBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: palette.cardBorder),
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
                        Expanded(
                          child:
                              snapshot.connectionState ==
                                      ConnectionState.waiting &&
                                  !snapshot.hasData
                              ? Center(
                                  child: CircularProgressIndicator(
                                    color: palette.primary,
                                  ),
                                )
                              : switch (_activeKind) {
                                  SharedMediaKind.image => _buildImagesGrid(
                                    palette,
                                    media.images,
                                  ),
                                  SharedMediaKind.document => _buildListView(
                                    palette: palette,
                                    items: media.documents,
                                    emptyIcon: Icons.description_outlined,
                                    emptyTitle: 'No documents yet',
                                    emptySubtitle:
                                        'Files and documents shared here will appear in this list.',
                                    rowIcon: Icons.insert_drive_file_outlined,
                                    badgeColor: const Color(0xFFF59E0B),
                                    copyLabel: 'Document link',
                                  ),
                                  SharedMediaKind.link => _buildListView(
                                    palette: palette,
                                    items: media.links,
                                    emptyIcon: Icons.link_off_rounded,
                                    emptyTitle: 'No links yet',
                                    emptySubtitle:
                                        'Links sent in this conversation will appear here.',
                                    rowIcon: Icons.link_rounded,
                                    badgeColor: palette.primary,
                                    copyLabel: 'Link',
                                  ),
                                },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
