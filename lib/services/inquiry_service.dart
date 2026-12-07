import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import 'package:dormease/core/config/current_user.dart';
import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/inquiry_model.dart';
import 'package:dormease/services/dorm_service.dart';

/// Handles student inquiries using Supabase.
class InquiryService {
  InquiryService({DormService? dormService})
    : _dormService = dormService ?? DormService();

  final DormService _dormService;

  SupabaseClient get _client => Supabase.instance.client;

  String get _studentId {
    if (!SupabaseConfig.isConfigured || !CurrentUser.isLoggedIn) {
      throw StateError('A logged-in student is required.');
    }

    return CurrentUser.id!;
  }

  /// Sends a new inquiry to Supabase.
  Future<Inquiry> sendInquiry({
    required Dorm dorm,
    required String subject,
    required String message,
  }) async {
    final studentId = _studentId;

    final response = await _client
        .from('inquiries')
        .insert({
          'student_id': studentId,
          'dormitory_id': dorm.id,
          'subject': subject,
          'message': message,
          'status': 'awaiting',
          'is_read': true,
        })
        .select()
        .single();

    return _fromRow(response, dorm);
  }

  /// Retrieves all inquiries belonging to the logged-in student.
  Future<List<Inquiry>> fetchMyInquiries() async {
    final studentId = _studentId;

    final response = await _client
        .from('inquiries')
        .select()
        .eq('student_id', studentId)
        .order('created_at', ascending: false);

    final records = List<Map<String, dynamic>>.from(response);

    if (records.isEmpty) return [];

    final dormIds = records
        .map((row) => row['dormitory_id'].toString())
        .toSet()
        .toList();

    final dorms = await _dormService.fetchByIds(dormIds);
    final dormsById = {for (final dorm in dorms) dorm.id: dorm};

    final inquiries = <Inquiry>[];

    for (final row in records) {
      final dormId = row['dormitory_id'].toString();
      final dorm = dormsById[dormId];

      // Do not display an inquiry without its associated dorm.
      if (dorm == null) {
        continue;
      }

      inquiries.add(_fromRow(row, dorm));
    }

    return inquiries;
  }

  /// Marks an inquiry as read for the logged-in student.
  Future<void> markRead(String inquiryId) async {
    final studentId = _studentId;

    await _client
        .from('inquiries')
        .update({'is_read': true})
        .eq('id', inquiryId)
        .eq('student_id', studentId);
  }

  /// Deletes an inquiry belonging to the logged-in student.
  Future<void> delete(String inquiryId) async {
    final studentId = _studentId;

    await _client
        .from('inquiries')
        .delete()
        .eq('id', inquiryId)
        .eq('student_id', studentId);
  }

  Inquiry _fromRow(Map<String, dynamic> row, Dorm dorm) {
    final createdAt = DateTime.parse(row['created_at'].toString());

    final repliedAtValue = row['replied_at'];

    return Inquiry(
      id: row['id'].toString(),
      dorm: dorm,
      subject: row['subject']?.toString() ?? '',
      message: row['message']?.toString() ?? '',
      createdAt: createdAt,
      status: _parseStatus(row['status']?.toString()),
      reply: row['reply']?.toString(),
      repliedAt: repliedAtValue == null
          ? null
          : DateTime.parse(repliedAtValue.toString()),
      isRead: row['is_read'] as bool? ?? true,
    );
  }

  InquiryStatus _parseStatus(String? value) {
    switch (value?.toLowerCase()) {
      case 'replied':
        return InquiryStatus.replied;
      case 'closed':
        return InquiryStatus.closed;
      case 'awaiting':
      default:
        return InquiryStatus.awaiting;
    }
  }
}
