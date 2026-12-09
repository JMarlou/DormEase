import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dormease/services/owner_helpers.dart' show kPhotosBucket;

class DormPhoto {
  const DormPhoto(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

class DormStats {
  const DormStats({
    required this.listings,
    required this.available,
    required this.pendingVisits,
    required this.unansweredInquiries,
  });
  final int listings;
  final int available;
  final int pendingVisits;
  final int unansweredInquiries;
}

class OwnerDormService {
  SupabaseClient get _db => Supabase.instance.client;
  static const _select = '*, rooms(*), dorm_images(*)';

  String get _uid {
    final user = _db.auth.currentUser;
    if (user == null) throw const AuthException('Not signed in');
    return user.id;
  }

  /// Flattens dormitory + first room + photos into one map for the screens:
  /// room_type, price, capacity, available_slots, amenities, image_urls.
  Map<String, dynamic> _flatten(Map<String, dynamic> d) {
    final rooms = List<Map<String, dynamic>>.from(d['rooms'] ?? const []);
    final imgs = List<Map<String, dynamic>>.from(d['dorm_images'] ?? const [])
      ..sort((a, b) => ((a['display_order'] as num?) ?? 0)
          .compareTo((b['display_order'] as num?) ?? 0));
    final room = rooms.isEmpty ? null : rooms.first;
    return {
      ...d,
      'room_id': room?['id'],
      'room_type': (room?['room_type'] as String?) ?? 'Single',
      'price': (room?['monthly_price'] as num?)?.toInt() ?? 0,
      'capacity': room?['capacity'],
      'available_slots': (room?['available_slots'] as num?)?.toInt() ?? 0,
      'amenities': List<String>.from(room?['amenities'] ?? const []),
      'image_urls': [for (final i in imgs) i['image_url'] as String],
    };
  }

  Future<List<Map<String, dynamic>>> fetchMine() async {
    final rows = await _db
        .from('dormitories')
        .select(_select)
        .eq('landlord_id', _uid)
        .neq('status', 'archived')
        .order('created_at', ascending: false);
    return [for (final r in rows) _flatten(r)];
  }

  Future<DormStats> fetchStats() async {
    final dorms = await fetchMine();
    final ids = dorms.map((d) => d['id'] as String).toList();
    if (ids.isEmpty) {
      return const DormStats(
          listings: 0, available: 0, pendingVisits: 0, unansweredInquiries: 0);
    }
    final pending = await _db
        .from('visit_requests')
        .select('id')
        .inFilter('dormitory_id', ids)
        .eq('status', 'pending')
        .isFilter('proposed_date', null);
    final unanswered = await _db
        .from('inquiries')
        .select('id')
        .inFilter('dormitory_id', ids)
        .eq('status', 'pending');
    return DormStats(
      listings: dorms.length,
      available: dorms
          .where((d) =>
              d['status'] == 'published' && (d['available_slots'] as int) > 0)
          .length,
      pendingVisits: pending.length,
      unansweredInquiries: unanswered.length,
    );
  }

  /// Creates the dorm (published), its room, and uploads photos.
  /// It shows on Home after a refresh.
  Future<Map<String, dynamic>> add({
    required String name,
    required String address,
    String contactNumber = '',
    String description = '',
    required String roomType,
    required int price,
    int? capacity,
    int availableSlots = 1,
    List<String> amenities = const [],
    List<DormPhoto> photos = const [],
  }) async {
    final dorm = await _db
        .from('dormitories')
        .insert({
          'landlord_id': _uid,
          'name': name,
          'address': address,
          'contact_number': contactNumber.isEmpty ? null : contactNumber,
          'description': description.isEmpty ? null : description,
          'status': 'published',
        })
        .select()
        .single();
    final id = dorm['id'] as String;

    try {
      await _db.from('rooms').insert({
        'dormitory_id': id,
        'room_name': '$roomType room',
        'room_type': roomType,
        'monthly_price': price,
        'capacity': ?capacity,
        'available_slots': availableSlots,
        'amenities': amenities,
      });
      await _addPhotos(id, photos, 0);
    } catch (_) {
      // Don't leave a half-made listing on Home.
      await setStatus(id, 'archived');
      rethrow;
    }
    return _fetchOne(id);
  }

  Future<Map<String, dynamic>> update(
    String dormId, {
    required String name,
    required String address,
    String contactNumber = '',
    String description = '',
    required String roomType,
    required int price,
    int? capacity,
    required int availableSlots,
    List<String> amenities = const [],
    List<DormPhoto> addPhotos = const [],
    List<String> removePhotoUrls = const [],
  }) async {
    await _db
        .from('dormitories')
        .update({
          'name': name,
          'address': address,
          'contact_number': contactNumber.isEmpty ? null : contactNumber,
          'description': description.isEmpty ? null : description,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', dormId)
        .eq('landlord_id', _uid);

    final roomData = {
      'room_type': roomType,
      'monthly_price': price,
      'capacity': ?capacity,
      'available_slots': availableSlots,
      'amenities': amenities,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final rooms = await _db
        .from('rooms')
        .select('id')
        .eq('dormitory_id', dormId)
        .order('created_at')
        .limit(1);
    if (rooms.isEmpty) {
      await _db.from('rooms').insert(
          {...roomData, 'dormitory_id': dormId, 'room_name': '$roomType room'});
    } else {
      await _db.from('rooms').update(roomData).eq('id', rooms.first['id']);
    }

    if (removePhotoUrls.isNotEmpty) {
      final paths =
          removePhotoUrls.map(_pathFromUrl).whereType<String>().toList();
      if (paths.isNotEmpty) {
        await _db.storage.from(kPhotosBucket).remove(paths);
      }
      await _db
          .from('dorm_images')
          .delete()
          .eq('dormitory_id', dormId)
          .inFilter('image_url', removePhotoUrls);
    }
    final existing =
        await _db.from('dorm_images').select('id').eq('dormitory_id', dormId);
    await _addPhotos(dormId, addPhotos, existing.length);

    return _fetchOne(dormId);
  }

  /// Sets how many slots are open in the listing's room(s).
  Future<void> setAvailability(String dormId, int availableSlots) async {
    await _db
        .from('rooms')
        .update({'available_slots': availableSlots}).eq('dormitory_id', dormId);
  }

  /// 'published' | 'draft' | 'archived'
  Future<void> setStatus(String dormId, String status) async {
    await _db
        .from('dormitories')
        .update({'status': status})
        .eq('id', dormId)
        .eq('landlord_id', _uid);
  }

  /// "Delete" = archive. Hard delete would fail while inquiries, reviews or
  /// favorites still point at the dorm (no ON DELETE CASCADE in the schema).
  Future<void> delete(String dormId) => setStatus(dormId, 'archived');

  // ---- helpers ------------------------------------------------------

  Future<Map<String, dynamic>> _fetchOne(String id) async {
    final row =
        await _db.from('dormitories').select(_select).eq('id', id).single();
    return _flatten(row);
  }

  Future<void> _addPhotos(
      String dormId, List<DormPhoto> photos, int startOrder) async {
    if (photos.isEmpty) return;
    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < photos.length; i++) {
      final safe = photos[i].name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final path =
          '$_uid/$dormId/${DateTime.now().millisecondsSinceEpoch}_${i}_$safe';
      await _db.storage.from(kPhotosBucket).uploadBinary(
            path,
            photos[i].bytes,
            fileOptions: FileOptions(contentType: _mime(safe)),
          );
      rows.add({
        'dormitory_id': dormId,
        'image_url': _db.storage.from(kPhotosBucket).getPublicUrl(path),
        'display_order': startOrder + i,
      });
    }
    await _db.from('dorm_images').insert(rows);
  }

  String? _pathFromUrl(String url) {
    final marker = '/$kPhotosBucket/';
    final i = url.indexOf(marker);
    return i == -1 ? null : url.substring(i + marker.length);
  }

  String _mime(String name) => switch (name.split('.').last.toLowerCase()) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
}