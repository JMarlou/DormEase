import 'package:flutter/foundation.dart';

import 'package:dormease/core/models/notification_model.dart';

/// In-memory store with sample data.
/// TODO: replace with Firebase Cloud Messaging / Supabase later.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider() {
    _seed();
  }

  final List<AppNotification> _items = [];
  final Set<NotificationCategory> _enabled = {...NotificationCategory.values};

  List<AppNotification> get notifications => List.unmodifiable(_items);
  int get unreadCount => _items.where((n) => !n.isRead).length;

  bool isEnabled(NotificationCategory category) => _enabled.contains(category);

  void setEnabled(NotificationCategory category, bool value) {
    if (value) {
      _enabled.add(category);
    } else {
      _enabled.remove(category);
    }
    notifyListeners();
  }

  /// Ignored if the user turned that category off in settings.
  void add({
    required NotificationType type,
    required String title,
    required String body,
  }) {
    final notification = AppNotification(
      id: 'n${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      title: title,
      body: body,
      createdAt: DateTime.now(),
    );
    if (!isEnabled(notification.category)) return;
    _items.insert(0, notification);
    notifyListeners();
  }

  void markRead(String id) {
    final index = _items.indexWhere((n) => n.id == id);
    if (index == -1 || _items[index].isRead) return;
    _items[index].isRead = true;
    notifyListeners();
  }

  void markAllRead() {
    for (final n in _items) {
      n.isRead = true;
    }
    notifyListeners();
  }

  AppNotification? remove(String id) {
    final index = _items.indexWhere((n) => n.id == id);
    if (index == -1) return null;
    final removed = _items.removeAt(index);
    notifyListeners();
    return removed;
  }

  /// Used by the Undo action after a swipe delete.
  void restore(AppNotification notification) {
    _items.add(notification);
    _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  void _seed() {
    final now = DateTime.now();
    _items.addAll([
      AppNotification(
        id: 'n1',
        type: NotificationType.visitConfirmed,
        title: 'Your visit is confirmed',
        body: 'Mabini House · Sat, 28 Nov · 10:00 AM',
        createdAt: now.subtract(const Duration(minutes: 12)),
      ),
      AppNotification(
        id: 'n2',
        type: NotificationType.inquiryReply,
        title: 'Ms. Lorna replied to your inquiry',
        body: 'Yes, we have a shared room available. You are welcome to book a visit this week.',
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      AppNotification(
        id: 'n3',
        type: NotificationType.newListing,
        title: 'New listing: Maple Residence',
        body: 'A single room near campus is now available for ₱3,800 / month.',
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: true,
      ),
      AppNotification(
        id: 'n4',
        type: NotificationType.inquirySent,
        title: 'Your inquiry was sent',
        body: 'Mabini House · Room availability',
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        isRead: true,
      ),
      AppNotification(
        id: 'n5',
        type: NotificationType.visitReminder,
        title: 'Visit reminder',
        body: 'Your visit to GCH Dormitory is tomorrow at 2:00 PM.',
        createdAt: now.subtract(const Duration(days: 1, hours: 5)),
        isRead: true,
      ),
      AppNotification(
        id: 'n6',
        type: NotificationType.newListing,
        title: 'New listing: Dela Cruz Bedspace',
        body: 'A bedspace near campus is now available for ₱1,800 / month.',
        createdAt: now.subtract(const Duration(days: 3)),
        isRead: true,
      ),
    ]);
  }
}

/// One shared instance for now.
final NotificationProvider notificationProvider = NotificationProvider();