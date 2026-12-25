enum NotificationFilter {
  all('All'),
  unread('Unread'),
  requests('Requests');

  const NotificationFilter(this.label);

  final String label;
}
