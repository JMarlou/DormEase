import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dormease/services/owner_helpers.dart' show attachStudentNames;

class OwnerInquiryService {
  SupabaseClient get _db => Supabase.instance.client;

  String get _uid {
    final user = _db.auth.currentUser;
    if (user == null) throw const AuthException('Not signed in');
    return user.id;
  }

  /// Inquiries for this landlord's dorms. DB status pending/responded is
  /// mapped to awaiting/replied for the screens.
  Future<List<Map<String, dynamic>>> fetchForMyDorms() async {
    final rows = await _db
        .from('inquiries')
        .select('*, dorm:dormitories!inner(name, landlord_id)')
        .eq('dorm.landlord_id', _uid)
        .order('created_at', ascending: false);
    final mapped = [
      for (final r in rows)
        {
          ...r,
          'status': switch (r['status']) {
            'pending' => 'awaiting',
            'responded' => 'replied',
            final s => s,
          },
        },
    ];
    return attachStudentNames(_db, mapped);
  }

  /// Contract with Member 1: update ONLY reply, status, replied_at and
  /// is_read = false. Never touch any other column.
  Future<void> reply(String inquiryId, String text) async {
    await _db.from('inquiries').update({
      'reply': text.trim(),
      'status': 'responded',
      'replied_at': DateTime.now().toUtc().toIso8601String(),
      'is_read': false,
    }).eq('id', inquiryId);
  }
}