class ChatPreview {
  const ChatPreview({
    required this.chatId,
    required this.title,
    required this.lastMessage,
    required this.timeLabel,
    this.photoUrl,
    this.isGroup = false,
    this.unreadCount = 0,
  });

  final String chatId;
  final String title;
  final String lastMessage;
  final String timeLabel;
  final String? photoUrl;
  final bool isGroup;
  final int unreadCount;
}
