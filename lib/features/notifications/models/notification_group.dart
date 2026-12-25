import 'notification_item.dart';

class NotificationGroup {
  const NotificationGroup({
    required this.title,
    required this.items,
  });

  final String title;
  final List<AppNotification> items;

  static List<NotificationGroup> groupByDate(
    List<AppNotification> notifications, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final todayStart = DateTime(reference.year, reference.month, reference.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));

    final today = <AppNotification>[];
    final yesterday = <AppNotification>[];
    final earlier = <AppNotification>[];

    for (final item in notifications) {
      final date = item.createdAt;
      if (!date.isBefore(todayStart)) {
        today.add(item);
      } else if (!date.isBefore(yesterdayStart)) {
        yesterday.add(item);
      } else {
        earlier.add(item);
      }
    }

    return [
      if (today.isNotEmpty) NotificationGroup(title: 'Today', items: today),
      if (yesterday.isNotEmpty)
        NotificationGroup(title: 'Yesterday', items: yesterday),
      if (earlier.isNotEmpty)
        NotificationGroup(title: 'Earlier', items: earlier),
    ];
  }
}
