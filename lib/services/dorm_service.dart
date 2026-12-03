import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/dorm_model.dart';

/// Reads dorms from the `dorm_listings` view (published dorms only).
/// Screens never call Supabase directly. Without Supabase keys it returns
/// the sample dorms, so the app still runs.
class DormService {
  SupabaseClient get _client => Supabase.instance.client;

  /// Nearest dorms first.
  Future<List<Dorm>> fetchDorms() async {
    if (!SupabaseConfig.isConfigured) return sampleDorms;

    final rows = await _client
        .from('dorm_listings')
        .select()
        .order('distance_m', ascending: true);

    return rows.map(_fromRow).toList();
  }

  Future<Dorm?> fetchDorm(String id) async {
    if (!SupabaseConfig.isConfigured) {
      return sampleDorms.where((d) => d.id == id).firstOrNull;
    }

    final row = await _client
        .from('dorm_listings')
        .select()
        .eq('id', id)
        .maybeSingle();

    return row == null ? null : _fromRow(row);
  }

    /// Used by Saved. Returns the dorms for the given ids (any order).
  Future<List<Dorm>> fetchByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    if (!SupabaseConfig.isConfigured) {
      return sampleDorms.where((d) => ids.contains(d.id)).toList();
    }

    final rows =
        await _client.from('dorm_listings').select().inFilter('id', ids);
    return rows.map(_fromRow).toList();
  }

  Dorm _fromRow(Map<String, dynamic> m) => Dorm(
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