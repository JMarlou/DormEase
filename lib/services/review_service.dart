import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import 'package:dormease/core/models/review_model.dart';

/// Reads reviews from the `dorm_reviews` view and writes to `reviews`.
/// Methods throw on failure; ReviewProvider catches the errors.
class ReviewService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Review>> list(String dormId) async {
    final rows = await _client
        .from('dorm_reviews')
        .select()
        .eq('dormitory_id', dormId)
        .order('created_at', ascending: false);
    return rows.map(_fromRow).toList();
  }

  /// Creates or updates the student's review (one per dorm).
  Future<void> saveMine({
    required String userId,
    required String dormId,
    required int rating,
    required String comment,
  }) async {
    await _client.from('reviews').upsert(
      {
        'student_id': userId,
        'dormitory_id': dormId,
        'rating': rating,
        'comment': comment,
      },
      onConflict: 'student_id,dormitory_id',
    );
  }

  Future<void> deleteMine({
    required String userId,
    required String dormId,
  }) async {
    await _client
        .from('reviews')
        .delete()
        .eq('student_id', userId)
        .eq('dormitory_id', dormId);
  }

  Review _fromRow(Map<String, dynamic> m) => Review(
        id: m['id'].toString(),
        dormId: m['dormitory_id'].toString(),
        rating: (m['rating'] as num).toInt(),
        comment: (m['comment'] as String?) ?? '',
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
        reviewerName: (m['reviewer_name'] as String?) ?? 'Student',
        isMine: (m['is_mine'] as bool?) ?? false,
      );
}