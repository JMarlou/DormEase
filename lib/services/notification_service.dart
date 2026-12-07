import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import 'package:dormease/core/models/notification_model.dart';

/// Talks to the `notifications` table. Rows are created by database
/// triggers, so the app only reads, marks as read, and deletes.
/// Methods throw on failure; NotificationProvider catches the errors.
class NotificationService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<AppNotification>> listMine(String userId) async {
    final rows = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(_fromRow).toList();
  }

  Future<void> markRead(String id) async {
    await _client.from('notifications').update({'is_read': true}).eq('id', id);
  }

  Future<void> markAllRead(String userId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  Future<void> delete(String id) async {
    await _client.from('notifications').delete().eq('id', id);
  }

  AppNotification _fromRow(Map<String, dynamic> m) => AppNotification(
        id: m['id'].toString(),
        type: _typeFrom(m['type'] as String?),
        title: (m['title'] as String?) ?? '',
        body: (m['message'] as String?) ?? '',
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
        isRead: (m['is_read'] as bool?) ?? false,
      );

  NotificationType _typeFrom(String? value) => switch (value) {
        'inquiry_reply' => NotificationType.inquiryReply,
        'inquiry_sent' => NotificationType.inquirySent,
        'new_inquiry' => NotificationType.newInquiry,
        'visit_confirmed' => NotificationType.visitConfirmed,
        'visit_update' => NotificationType.visitUpdate,
        'visit_reminder' => NotificationType.visitReminder,
        'new_visit_request' => NotificationType.newVisitRequest,
        'new_listing' => NotificationType.newListing,
        _ => NotificationType.general,
      };
}