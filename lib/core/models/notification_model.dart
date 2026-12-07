enum NotificationType {
  inquiryReply,
  inquirySent,
  newInquiry,
  visitConfirmed,
  visitUpdate,
  visitReminder,
  newVisitRequest,
  newListing,
  general,
}

enum NotificationCategory { inquiries, visits, listings, general }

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
        NotificationType.inquirySent ||
        NotificationType.newInquiry =>
          NotificationCategory.inquiries,
        NotificationType.visitConfirmed ||
        NotificationType.visitUpdate ||
        NotificationType.visitReminder ||
        NotificationType.newVisitRequest =>
          NotificationCategory.visits,
        NotificationType.newListing => NotificationCategory.listings,
        NotificationType.general => NotificationCategory.general,
      };
}