import 'package:flutter/foundation.dart';

import 'package:dormease/core/config/current_user.dart';
import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/services/dorm_service.dart';
import 'package:dormease/services/favorite_service.dart';

/// Saved dorms. Uses Supabase when configured and logged in, otherwise keeps
/// them in memory for the session, so the app never crashes without a backend.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({FavoriteService? service, DormService? dormService})
      : _service = service ?? FavoriteService(),
        _dormService = dormService ?? DormService();

  final FavoriteService _service;
  final DormService _dormService;

  /// Newest first (Map keeps insertion order). Keyed by dorm id.
  final Map<String, Dorm> _saved = {};

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  bool get _useBackend => SupabaseConfig.isConfigured && CurrentUser.isLoggedIn;

  List<Dorm> get dorms => _saved.values.toList();
  int get count => _saved.length;
  bool isFavorite(String dormId) => _saved.containsKey(dormId);

  bool get isLoading => _isLoading || !_hasLoaded;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_useBackend) {
        final ids = await _service.myFavoriteIds(CurrentUser.id!);
        final dorms = await _dormService.fetchByIds(ids);
        final byId = {for (final d in dorms) d.id: d};
        _saved
          ..clear()
          ..addEntries([
            for (final id in ids)
              if (byId[id] != null) MapEntry(id, byId[id]!),
          ]);
      }
    } catch (e) {
      debugPrint('FavoriteService error: $e');
      _errorMessage = e.toString();
    }

    _isLoading = false;
    _hasLoaded = true;
    notifyListeners();
  }

  /// Saves or unsaves a dorm. The heart updates instantly and is rolled back
  /// if the server call fails. Returns false on failure.
  Future<bool> toggle(Dorm dorm) async {
    final wasSaved = isFavorite(dorm.id);
    _setSaved(dorm, !wasSaved);
    notifyListeners();

    if (!_useBackend) return true;

    try {
      if (wasSaved) {
        await _service.remove(CurrentUser.id!, dorm.id);
      } else {
        await _service.add(CurrentUser.id!, dorm.id);
      }
      return true;
    } catch (e) {
      debugPrint('FavoriteService error: $e');
      _setSaved(dorm, wasSaved);
      notifyListeners();
      return false;
    }
  }

  void _setSaved(Dorm dorm, bool saved) {
    if (!saved) {
      _saved.remove(dorm.id);
    } else if (!_saved.containsKey(dorm.id)) {
      final previous = Map<String, Dorm>.of(_saved);
      _saved
        ..clear()
        ..[dorm.id] = dorm
        ..addAll(previous);
    }
  }
}

/// One shared instance for now.
final FavoriteProvider favoriteProvider = FavoriteProvider();