import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/visit_request_model.dart';

/// Talks to `visit_requests` (student side) and reads dorms from the
/// `dorm_listings` view. Methods throw on failure; VisitProvider catches.
class VisitService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<VisitRequest>> listMine(String userId) async {
    final rows = await _client
        .from('visit_requests')
        .select()
        .eq('student_id', userId)
        .order('requested_date', ascending: true);
    if (rows.isEmpty) return [];

    final ids = rows.map((r) => r['dormitory_id'].toString()).toSet().toList();
    final dormRows =
        await _client.from('dorm_listings').select().inFilter('id', ids);
    final dorms = {
      for (final d in dormRows) d['id'].toString(): _dormFromRow(d),
    };

    return rows.map((r) {
      final dormId = r['dormitory_id'].toString();
      return _fromRow(r, dorms[dormId] ?? _unknownDorm(dormId));
    }).toList();
  }

  Future<VisitRequest> request({
    required String userId,
    required Dorm dorm,
    required DateTime start,
    String note = '',
  }) async {
    final row = await _client
        .from('visit_requests')
        .insert({
          'student_id': userId,
          'dormitory_id': dorm.id,
          'requested_date': start.toUtc().toIso8601String(),
          'message': note,
          'status': 'pending',
        })
        .select()
        .single();
    return _fromRow(row, dorm);
  }

  Future<void> cancel(String id) async {
    await _client
        .from('visit_requests')
        .update({'status': 'cancelled'}).eq('id', id);
  }

  /// The student accepts the time the owner proposed.
  Future<void> acceptProposal({
    required String id,
    required DateTime newStart,
  }) async {
    await _client.from('visit_requests').update({
      'status': 'approved',
      'requested_date': newStart.toUtc().toIso8601String(),
      'proposed_date': null,
    }).eq('id', id);
  }

  // ---------- mapping ----------

  VisitRequest _fromRow(Map<String, dynamic> row, Dorm dorm) {
    final proposed = row['proposed_date'] as String?;
    final created = row['created_at'] as String?;

    return VisitRequest(
      id: row['id'].toString(),
      dorm: dorm,
      start: DateTime.parse(row['requested_date'] as String).toLocal(),
      note: (row['message'] as String?) ?? '',
      status: _statusFrom(row['status'] as String?, proposed != null),
      proposedStart:
          proposed == null ? null : DateTime.parse(proposed).toLocal(),
      createdAt: created == null ? null : DateTime.parse(created).toLocal(),
    );
  }

  VisitStatus _statusFrom(String? value, bool hasProposal) => switch (value) {
        'approved' => VisitStatus.confirmed,
        'declined' => VisitStatus.declined,
        'cancelled' => VisitStatus.cancelled,
        'completed' => VisitStatus.completed,
        _ => hasProposal ? VisitStatus.rescheduled : VisitStatus.pending,
      };

  Dorm _unknownDorm(String id) => Dorm(
        id: id,
        name: 'Dorm (unavailable)',
        category: 'Dormitory',
        roomType: 'Shared',
        price: 0,
        rating: 0,
        reviewCount: 0,
        distanceM: 0,
        status: DormStatus.available,
        ownerName: 'Dorm owner',
      );

  Dorm _dormFromRow(Map<String, dynamic> m) => Dorm(
        id: m['id'].toString(),
        name: (m['name'] as String?) ?? 'Dorm',
        category: (m['category'] as String?) ?? 'Dormitory',
        roomType: (m['room_type'] as String?) ?? 'Shared',
        price: (m['price'] as num?)?.toInt() ?? 0,
        rating: (m['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: (m['review_count'] as num?)?.toInt() ?? 0,
        distanceM: (m['distance_m'] as num?)?.toInt() ?? 0,
        status: switch (m['status']) {
          'almost_full' => DormStatus.almostFull,
          'fully_occupied' => DormStatus.fullyOccupied,
          _ => DormStatus.available,
        },
        roomsLeft: (m['rooms_left'] as num?)?.toInt() ?? 0,
        amenities: List<String>.from(m['amenities'] as List? ?? const []),
        imageAsset: m['image_url'] as String?,
        ownerName: (m['owner_name'] as String?) ?? 'Dorm owner',
        ownerPhone: (m['owner_phone'] as String?) ?? '',
      );
}