enum NotificationType {
  inquiryReply,
  inquirySent,
  visitConfirmed,
  visitReminder,
  newListing,
}

enum NotificationCategory { inquiries, visits, listings }

/// Named AppNotification so it does not clash with Flutter's Notification.
class AppNotification {
  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  bool isRead;

  NotificationCategory get category => switch (type) {
        NotificationType.inquiryReply ||
        NotificationType.inquirySent =>
          NotificationCategory.inquiries,
        NotificationType.visitConfirmed ||
        NotificationType.visitReminder =>
          NotificationCategory.visits,
        NotificationType.newListing => NotificationCategory.listings,
      };
}