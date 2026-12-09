import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dormease/services/owner_helpers.dart'
    show attachStudentNames, normalizeVisit, visitDateTime;

class OwnerVisitService {
  SupabaseClient get _db => Supabase.instance.client;

  String get _uid {
    final user = _db.auth.currentUser;
    if (user == null) throw const AuthException('Not signed in');
    return user.id;
  }

  /// Visits for this landlord's dorms. [status] uses screen names:
  /// 'pending' (new requests only), 'confirmed', 'declined', 'completed'...
  Future<List<Map<String, dynamic>>> fetchForMyDorms({String? status}) async {
    var query = _db
        .from('visit_requests')
        .select('*, dorm:dormitories!inner(name, landlord_id)')
        .eq('dorm.landlord_id', _uid);
    if (status == 'pending') {
      query = query.eq('status', 'pending').isFilter('proposed_date', null);
    } else if (status != null) {
      query = query.eq('status', status == 'confirmed' ? 'approved' : status);
    }
    final rows = await query.order('requested_date', ascending: true);
    return attachStudentNames(
        _db, [for (final r in rows) normalizeVisit(r)]);
  }

  Future<void> accept(String visitId) => _setStatus(visitId, 'approved');

  Future<void> decline(String visitId) => _setStatus(visitId, 'declined');

  Future<void> markCompleted(String visitId) =>
      _setStatus(visitId, 'completed');

  /// Proposes a new time. Stays 'pending' with proposed_date set; the student
  /// sees "New time proposed" and can accept it or cancel.
  Future<void> reschedule(
    String visitId, {
    required DateTime date,
    required String timeSlot,
  }) async {
    await _db.from('visit_requests').update({
      'status': 'pending',
      'proposed_date':
          visitDateTime(date, timeSlot).toUtc().toIso8601String(),
    }).eq('id', visitId);
  }

  Future<void> _setStatus(String visitId, String status) async {
    await _db
        .from('visit_requests')
        .update({'status': status}).eq('id', visitId);
  }
}