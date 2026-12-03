import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

/// Talks to the `favorites` table (student_id, dormitory_id).
/// Methods throw on failure; FavoriteProvider catches the errors.
class FavoriteService {
  SupabaseClient get _client => Supabase.instance.client;

  /// Newest first.
  Future<List<String>> myFavoriteIds(String userId) async {
    final rows = await _client
        .from('favorites')
        .select('dormitory_id')
        .eq('student_id', userId)
        .order('created_at', ascending: false);
    return rows.map((r) => r['dormitory_id'].toString()).toList();
  }

  Future<void> add(String userId, String dormId) async {
    await _client.from('favorites').upsert(
      {'student_id': userId, 'dormitory_id': dormId},
      onConflict: 'student_id,dormitory_id',
      ignoreDuplicates: true,
    );
  }

  Future<void> remove(String userId, String dormId) async {
    await _client
        .from('favorites')
        .delete()
        .eq('student_id', userId)
        .eq('dormitory_id', dormId);
  }
}