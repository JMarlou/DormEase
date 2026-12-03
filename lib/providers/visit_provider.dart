import 'package:flutter/foundation.dart';

import 'package:dormease/core/config/current_user.dart';
import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/visit_request_model.dart';
import 'package:dormease/services/visit_service.dart';

/// Student visit requests. Uses Supabase when configured and logged in,
/// otherwise in-memory sample data, so the app never crashes without a backend.
class VisitProvider extends ChangeNotifier {
  VisitProvider({VisitService? service}) : _service = service ?? VisitService();

  final VisitService _service;
  final List<VisitRequest> _visits = [];

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  bool get _useBackend => SupabaseConfig.isConfigured && CurrentUser.isLoggedIn;

  List<VisitRequest> get visits => List.unmodifiable(_visits);
  bool get isLoading => _isLoading || !_hasLoaded;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_useBackend) {
        final rows = await _service.listMine(CurrentUser.id!);
        _visits
          ..clear()
          ..addAll(rows);
      } else if (!_hasLoaded) {
        _visits
          ..clear()
          ..addAll(_sampleVisits());
      }
    } catch (e) {
      debugPrint('VisitService error: $e');
      _errorMessage = e.toString();
    }

    _isLoading = false;
    _hasLoaded = true;
    notifyListeners();
  }

  /// Returns the new request, or null if it failed.
  Future<VisitRequest?> request({
    required Dorm dorm,
    required DateTime start,
    String note = '',
  }) async {
    try {
      final VisitRequest created;
      if (_useBackend) {
        created = await _service.request(
          userId: CurrentUser.id!,
          dorm: dorm,
          start: start,
          note: note,
        );
      } else {
        created = VisitRequest(
          id: 'v${DateTime.now().microsecondsSinceEpoch}',
          dorm: dorm,
          start: start,
          note: note,
          createdAt: DateTime.now(),
        );
      }
      _visits.add(created);
      notifyListeners();
      return created;
    } catch (e) {
      debugPrint('VisitService error: $e');
      return null;
    }
  }

  Future<bool> cancel(String id) async {
    final index = _visits.indexWhere((v) => v.id == id);
    if (index == -1) return false;
    try {
      if (_useBackend) await _service.cancel(id);
      _visits[index]
        ..status = VisitStatus.cancelled
        ..proposedStart = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('VisitService error: $e');
      return false;
    }
  }

  /// The student accepts the time the owner proposed.
  Future<bool> acceptProposal(String id) async {
    final index = _visits.indexWhere((v) => v.id == id);
    if (index == -1) return false;
    final visit = _visits[index];
    final newStart = visit.proposedStart;
    if (newStart == null) return false;

    try {
      if (_useBackend) {
        await _service.acceptProposal(id: id, newStart: newStart);
      }
      visit
        ..start = newStart
        ..status = VisitStatus.confirmed
        ..proposedStart = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('VisitService error: $e');
      return false;
    }
  }

  List<VisitRequest> _sampleVisits() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      VisitRequest(
        id: 'v1',
        dorm: sampleDorms[0],
        start: today.add(const Duration(days: 1, hours: 10)),
        note: 'I would like to see the shared room.',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      VisitRequest(
        id: 'v2',
        dorm: sampleDorms[3],
        start: today.add(const Duration(days: 3, hours: 13)),
        status: VisitStatus.confirmed,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      VisitRequest(
        id: 'v3',
        dorm: sampleDorms[4],
        start: today.add(const Duration(days: 5, hours: 9)),
        status: VisitStatus.rescheduled,
        proposedStart: today.add(const Duration(days: 7, hours: 15)),
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      VisitRequest(
        id: 'v4',
        dorm: sampleDorms[1],
        start: today.subtract(const Duration(days: 4)).add(const Duration(hours: 9)),
        status: VisitStatus.completed,
        createdAt: now.subtract(const Duration(days: 8)),
      ),
    ];
  }
}

/// One shared instance for now.
final VisitProvider visitProvider = VisitProvider();