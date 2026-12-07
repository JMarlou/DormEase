import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dormease/core/config/current_user.dart';
import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/notification_model.dart';
import 'package:dormease/services/notification_service.dart';

/// Notifications. Uses Supabase when configured and logged in, otherwise
/// in-memory sample data, so the app never crashes without a backend.
/// With Supabase on, the database creates the notifications (triggers).
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({NotificationService? service})
      : _service = service ?? NotificationService();

  final NotificationService _service;

  final List<AppNotification> _items = [];
  final Set<NotificationCategory> _enabled = {...NotificationCategory.values};

  /// Swiped-away items wait here for a few seconds so Undo can still work.
  final Map<String, Timer> _pendingDeletes = {};

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  bool get _useBackend => SupabaseConfig.isConfigured && CurrentUser.isLoggedIn;

  /// Hides categories the user turned off in settings.
  List<AppNotification> get notifications =>
      List.unmodifiable(_items.where((n) => isEnabled(n.category)));

  int get unreadCount =>
      _items.where((n) => !n.isRead && isEnabled(n.category)).length;

  bool get isLoading => _isLoading || !_hasLoaded;
  String? get errorMessage => _errorMessage;

  bool isEnabled(NotificationCategory category) => _enabled.contains(category);

  void setEnabled(NotificationCategory category, bool value) {
    if (value) {
      _enabled.add(category);
    } else {
      _enabled.remove(category);
    }
    notifyListeners();
  }

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_useBackend) {
        final rows = await _service.listMine(CurrentUser.id!);
        _items
          ..clear()
          ..addAll(rows.where((n) => !_pendingDeletes.containsKey(n.id)));
      } else if (!_hasLoaded) {
        _items
          ..clear()
          ..addAll(_sample());
      }
    } catch (e) {
      debugPrint('NotificationService error: $e');
      _errorMessage = e.toString();
    }

    _isLoading = false;
    _hasLoaded = true;
    notifyListeners();
  }

  /// Sample mode only. With Supabase on, triggers create the rows.
  void add({
    required NotificationType type,
    required String title,
    required String body,
  }) {
    if (_useBackend) return;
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
    if (_useBackend) unawaited(_run(() => _service.markRead(id)));
  }

  void markAllRead() {
    for (final n in _items) {
      n.isRead = true;
    }
    notifyListeners();
    if (_useBackend) {
      unawaited(_run(() => _service.markAllRead(CurrentUser.id!)));
    }
  }

  /// Removes it from the list right away. The server delete happens after
  /// 5 seconds, so Undo (restore) can still cancel it.
  AppNotification? remove(String id) {
    final index = _items.indexWhere((n) => n.id == id);
    if (index == -1) return null;
    final removed = _items.removeAt(index);
    notifyListeners();

    if (_useBackend) {
      _pendingDeletes[id] = Timer(const Duration(seconds: 5), () {
        _pendingDeletes.remove(id);
        unawaited(_run(() => _service.delete(id)));
      });
    }
    return removed;
  }

  /// Used by the Undo action after a swipe delete.
  void restore(AppNotification notification) {
    _pendingDeletes.remove(notification.id)?.cancel();
    _items.add(notification);
    _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('NotificationService error: $e');
    }
  }

  List<AppNotification> _sample() {
    final now = DateTime.now();
    return [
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
        body: 'Mabini House · Room availability',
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
    ];
  }
}

/// One shared instance for now.
final NotificationProvider notificationProvider = NotificationProvider();