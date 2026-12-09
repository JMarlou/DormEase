import 'dart:math' as math;

import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/dorm_model.dart';

/// Retrieves dormitories and their related rooms, images, reviews, and owners.
///
/// The service reads from the project's `dormitories` table and related tables.
/// If Supabase is not configured, it returns the local sample data so the app
/// can still be previewed without a backend connection.
class DormService {
  DormService({
    this.campusLatitude,
    this.campusLongitude,
  });

  // Lazy access avoids requesting the Supabase client before initialization.
  SupabaseClient get _supabase => Supabase.instance.client;

  /// Optional campus coordinates used to calculate distance to each dorm.
  final double? campusLatitude;
  final double? campusLongitude;

  /// Retrieves all dormitories, newest first.
  Future<List<Dorm>> fetchDorms() {
    return _fetchDorms();
  }

  /// Retrieves one dormitory by ID.
  Future<Dorm?> fetchDorm(String id) async {
    final dorms = await fetchByIds([id]);
    return dorms.isEmpty ? null : dorms.first;
  }

  /// Retrieves dormitories matching [ids]. Used by the Saved Dorms feature.
  /// The returned order is not guaranteed; FavoriteProvider restores saved order.
  Future<List<Dorm>> fetchByIds(List<String> ids) {
    if (ids.isEmpty) return Future.value(<Dorm>[]);
    return _fetchDorms(ids: ids);
  }

  Future<List<Dorm>> _fetchDorms({List<String>? ids}) async {
    if (!SupabaseConfig.isConfigured) {
      if (ids == null) return sampleDorms;
      return sampleDorms.where((dorm) => ids.contains(dorm.id)).toList();
    }

    final dormResponse = ids == null
        ? await _supabase
            .from('dormitories')
            .select()
            .order('created_at', ascending: false)
        : await _supabase
            .from('dormitories')
            .select()
            .inFilter('id', ids)
            .order('created_at', ascending: false);

    final dormRecords = List<Map<String, dynamic>>.from(dormResponse);
    if (dormRecords.isEmpty) return [];

    final dormIds = dormRecords.map((dorm) => dorm['id'].toString()).toList();
    final landlordIds = dormRecords
        .map((dorm) => dorm['landlord_id'])
        .where((id) => id != null)
        .map((id) => id.toString())
        .toSet()
        .toList();

    // Fetch rooms belonging to the selected dormitories.
    final roomResponse = await _supabase
        .from('rooms')
        .select()
        .inFilter('dormitory_id', dormIds);
    final roomRecords = List<Map<String, dynamic>>.from(roomResponse);

    // Fetch dormitory photos in their configured display order.
    final imageResponse = await _supabase
        .from('dorm_images')
        .select()
        .inFilter('dormitory_id', dormIds)
        .order('display_order');
    final imageRecords = List<Map<String, dynamic>>.from(imageResponse);

    // Fetch ratings so the card can show an average and review count.
    final reviewResponse = await _supabase
        .from('reviews')
        .select('dormitory_id, rating')
        .inFilter('dormitory_id', dormIds);
    final reviewRecords = List<Map<String, dynamic>>.from(reviewResponse);

    // A dormitory can still be displayed if no landlord profile is available.
    final List<Map<String, dynamic>> profileRecords;
    if (landlordIds.isEmpty) {
      profileRecords = [];
    } else {
      final profileResponse = await _supabase
          .from('profiles')
          .select('id, full_name, phone')
          .inFilter('id', landlordIds);
      profileRecords = List<Map<String, dynamic>>.from(profileResponse);
    }

    final roomsByDorm = <String, List<Map<String, dynamic>>>{};
    for (final room in roomRecords) {
      final dormId = room['dormitory_id'].toString();
      roomsByDorm.putIfAbsent(dormId, () => []).add(room);
    }

    final imagesByDorm = <String, List<Map<String, dynamic>>>{};
    for (final image in imageRecords) {
      final dormId = image['dormitory_id'].toString();
      imagesByDorm.putIfAbsent(dormId, () => []).add(image);
    }

    final ratingsByDorm = <String, List<int>>{};
    for (final review in reviewRecords) {
      final dormId = review['dormitory_id'].toString();
      final rating = _toInt(review['rating']);
      ratingsByDorm.putIfAbsent(dormId, () => []).add(rating);
    }

    final profilesById = <String, Map<String, dynamic>>{
      for (final profile in profileRecords) profile['id'].toString(): profile,
    };

    return dormRecords.map((record) {
      final dormId = record['id'].toString();
      final roomMaps = roomsByDorm[dormId] ?? [];
      final rooms = roomMaps.map(DormRoom.fromMap).toList();

      final totalAvailable = rooms.fold<int>(
        0,
        (total, room) => total + room.availableSlots,
      );

      final dormImages = imagesByDorm[dormId] ?? [];
      final imageUrl = dormImages.isNotEmpty
          ? dormImages.first['image_url']?.toString()
          : null;

      final ratings = ratingsByDorm[dormId] ?? [];
      final averageRating = ratings.isEmpty
          ? 0.0
          : ratings.reduce((a, b) => a + b) / ratings.length;

      final landlordId = record['landlord_id']?.toString();
      final landlord = landlordId == null ? null : profilesById[landlordId];
      final contactNumber = record['contact_number']?.toString() ?? '';
      final firstRoom = rooms.isNotEmpty ? rooms.first : null;

      final calculatedStatus = totalAvailable > 0
          ? DormStatus.available
          : DormStatus.fullyOccupied;

      final landlordPhone = landlord?['phone']?.toString() ?? '';

      return Dorm(
        id: dormId,
        name: record['name']?.toString() ?? '',
        category: 'Dormitory',
        roomType: firstRoom?.roomType ?? 'Not specified',
        price: firstRoom?.monthlyPrice ?? 0,
        rating: averageRating,
        reviewCount: ratings.length,
        distanceM: _calculateDistance(
          _toDouble(record['latitude']),
          _toDouble(record['longitude']),
        ),
        status: calculatedStatus,
        roomsLeft: totalAvailable,
        rooms: rooms,
        amenities: rooms
            .expand((room) => room.amenities)
            .toSet()
            .toList(),
        imageUrl: imageUrl,
        description: record['description']?.toString() ?? '',
        address: record['address']?.toString() ?? '',
        latitude: _toDouble(record['latitude']),
        longitude: _toDouble(record['longitude']),
        contactNumber: contactNumber,
        ownerName: landlord?['full_name']?.toString() ?? 'Landlord',
        ownerPhone: landlordPhone.isNotEmpty ? landlordPhone : contactNumber,
      );
    }).toList();
  }

  /// Calculates straight-line distance from campus to a dormitory.
  /// Returns zero if either coordinate or the campus coordinates are missing.
  int _calculateDistance(double? latitude, double? longitude) {
    if (latitude == null ||
        longitude == null ||
        campusLatitude == null ||
        campusLongitude == null) {
      return 0;
    }

    const earthRadius = 6371000.0;
    final lat1 = _degreesToRadians(campusLatitude!);
    final lat2 = _degreesToRadians(latitude);
    final latDifference = _degreesToRadians(latitude - campusLatitude!);
    final lonDifference = _degreesToRadians(longitude - campusLongitude!);

    final a = math.pow(math.sin(latDifference / 2), 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.pow(math.sin(lonDifference / 2), 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return (earthRadius * c).round();
  }

  double _degreesToRadians(double degrees) => degrees * math.pi / 180;

  double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.round();
    return int.tryParse(value.toString()) ?? 0;
  }
}
