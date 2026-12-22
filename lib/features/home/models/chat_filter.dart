enum ChatFilter {
  all('All'),
  unread('Unread'),
  groupChats('Group Chats');

  const ChatFilter(this.label);
  final String label;
}
