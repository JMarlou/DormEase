import 'package:flutter/foundation.dart';

import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/services/dorm_service.dart';

/// Loads dorms once and exposes loading / error state to the UI.
class DormProvider extends ChangeNotifier {
  DormProvider({DormService? service}) : _service = service ?? DormService();

  final DormService _service;

  List<Dorm> _dorms = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<Dorm> get dorms => _dorms;

  /// True until the first load finishes, and during every reload.
  bool get isLoading => _isLoading || !_hasLoaded;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _dorms = await _service.fetchDorms();
    } catch (e) {
      debugPrint('DormService error: $e');
      _errorMessage = e.toString();
    }

    _isLoading = false;
    _hasLoaded = true;
    notifyListeners();
  }
}

/// One shared instance for now.
final DormProvider dormProvider = DormProvider();