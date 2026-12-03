import 'package:flutter/foundation.dart';

import 'package:dormease/core/config/current_user.dart';
import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/review_model.dart';
import 'package:dormease/providers/dorm_provider.dart';
import 'package:dormease/services/review_service.dart';

/// Reviews per dorm. Reading works for everyone. Writing needs a logged-in
/// student. Without Supabase keys it uses in-memory sample reviews.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({ReviewService? service})
      : _service = service ?? ReviewService();

  final ReviewService _service;
  final Map<String, List<Review>> _byDorm = {};
  final Set<String> _loading = {};
  final Map<String, String> _errors = {};

  List<Review> reviewsFor(String dormId) => _byDorm[dormId] ?? const [];
  bool hasLoaded(String dormId) => _byDorm.containsKey(dormId);
  bool isLoading(String dormId) => _loading.contains(dormId);
  String? errorFor(String dormId) => _errors[dormId];

  Review? mine(String dormId) {
    for (final r in reviewsFor(dormId)) {
      if (r.isMine) return r;
    }
    return null;
  }

  double averageFor(String dormId) {
    final list = reviewsFor(dormId);
    if (list.isEmpty) return 0;
    return list.fold<int>(0, (sum, r) => sum + r.rating) / list.length;
  }

  Future<void> load(String dormId) async {
    if (_loading.contains(dormId)) return;
    _loading.add(dormId);
    _errors.remove(dormId);
    notifyListeners();

    try {
      if (SupabaseConfig.isConfigured) {
        _byDorm[dormId] = await _service.list(dormId);
      } else {
        _byDorm.putIfAbsent(dormId, () => _sample(dormId));
      }
    } catch (e) {
      debugPrint('ReviewService error: $e');
      _errors[dormId] = e.toString();
    }

    _loading.remove(dormId);
    notifyListeners();
  }

  /// Creates or updates the current user's review. Returns false on failure.
  Future<bool> saveMine({
    required Dorm dorm,
    required int rating,
    required String comment,
  }) async {
    try {
      if (SupabaseConfig.isConfigured) {
        if (!CurrentUser.isLoggedIn) return false;
        await _service.saveMine(
          userId: CurrentUser.id!,
          dormId: dorm.id,
          rating: rating,
          comment: comment,
        );
        _byDorm[dorm.id] = await _service.list(dorm.id);
        dormProvider.load(); // refresh the rating shown on dorm cards
      } else {
        final list = [...reviewsFor(dorm.id)]..removeWhere((r) => r.isMine);
        list.insert(
          0,
          Review(
            id: 'r${DateTime.now().microsecondsSinceEpoch}',
            dormId: dorm.id,
            rating: rating,
            comment: comment,
            createdAt: DateTime.now(),
            reviewerName: 'You',
            isMine: true,
          ),
        );
        _byDorm[dorm.id] = list;
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('ReviewService error: $e');
      return false;
    }
  }

  Future<bool> deleteMine(Dorm dorm) async {
    try {
      if (SupabaseConfig.isConfigured) {
        if (!CurrentUser.isLoggedIn) return false;
        await _service.deleteMine(userId: CurrentUser.id!, dormId: dorm.id);
        _byDorm[dorm.id] = await _service.list(dorm.id);
        dormProvider.load();
      } else {
        _byDorm[dorm.id] = [...reviewsFor(dorm.id)]
          ..removeWhere((r) => r.isMine);
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('ReviewService error: $e');
      return false;
    }
  }

  List<Review> _sample(String dormId) {
    final now = DateTime.now();
    return [
      Review(
        id: '$dormId-s1',
        dormId: dormId,
        rating: 5,
        comment: 'Clean rooms and a very friendly owner. Walking distance to campus!',
        createdAt: now.subtract(const Duration(days: 3)),
        reviewerName: 'Maria',
      ),
      Review(
        id: '$dormId-s2',
        dormId: dormId,
        rating: 4,
        comment: 'Good value for the price. The Wi-Fi can be slow at night.',
        createdAt: now.subtract(const Duration(days: 12)),
        reviewerName: 'John',
      ),
    ];
  }
}

/// One shared instance for now.
final ReviewProvider reviewProvider = ReviewProvider();