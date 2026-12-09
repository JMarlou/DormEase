import 'package:flutter/foundation.dart';

import 'package:dormease/core/config/current_user.dart';
import 'package:dormease/core/config/supabase_config.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/inquiry_model.dart';
import 'package:dormease/services/inquiry_service.dart';

/// Manages student inquiries using Supabase with sample-data fallback.
class InquiryProvider extends ChangeNotifier {
  InquiryProvider({InquiryService? service})
    : _service = service ?? InquiryService() {
    _seed();
  }

  final InquiryService _service;
  final List<Inquiry> _inquiries = [];

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  bool get _useBackend => SupabaseConfig.isConfigured && CurrentUser.isLoggedIn;

  List<Inquiry> get inquiries => List.unmodifiable(_inquiries);

  int get unreadCount => _inquiries.where((i) => !i.isRead).length;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  /// Retrieves the latest inquiries from Supabase.
  /// Sample data remains available when the backend cannot be used.
  Future<void> load() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_useBackend) {
        final latest = await _service.fetchMyInquiries();

        _inquiries
          ..clear()
          ..addAll(latest);
      } else if (_inquiries.isEmpty) {
        _seed();
      }
    } catch (error, stackTrace) {
      debugPrint('InquiryProvider load error: $error');
      debugPrintStack(stackTrace: stackTrace);

      _errorMessage = 'Unable to refresh inquiries. Showing saved sample data.';

      if (_inquiries.isEmpty) {
        _seed();
      }
    } finally {
      _isLoading = false;
      _hasLoaded = true;
      notifyListeners();
    }
  }

  /// Sends an inquiry. Returns the created inquiry.
  /// Without an authenticated backend, it is kept locally for the session.
  Future<Inquiry> add({
    required Dorm dorm,
    required String subject,
    required String message,
  }) async {
        debugPrint(
      'INQUIRY BACKEND CHECK: '
      'configured=${SupabaseConfig.isConfigured}, '
      'loggedIn=${CurrentUser.isLoggedIn}, '
      'userIdPresent=${CurrentUser.id != null}',
    );
    if (_useBackend) {
      try {
        final inquiry = await _service.sendInquiry(
          dorm: dorm,
          subject: subject,
          message: message,
        );

        _inquiries.insert(0, inquiry);
        _errorMessage = null;
        notifyListeners();

        return inquiry;
      } catch (error, stackTrace) {
        debugPrint('InquiryProvider send error: $error');
        debugPrintStack(stackTrace: stackTrace);

        _errorMessage = 'The inquiry could not be sent to the server. It was saved locally for this session.';
      }
    }

    final now = DateTime.now();
    final inquiry = Inquiry(
      id: 'local_${now.microsecondsSinceEpoch}',
      dorm: dorm,
      subject: subject,
      message: message,
      createdAt: now,
    );

    _inquiries.insert(0, inquiry);
    notifyListeners();

    return inquiry;
  }

  /// Marks an inquiry as read.
  Future<void> markRead(String id) async {
    final index = _inquiries.indexWhere((i) => i.id == id);
    if (index == -1 || _inquiries[index].isRead) return;

    final inquiry = _inquiries[index];
    inquiry.isRead = true;
    notifyListeners();

    if (!_useBackend || id.startsWith('local_')) return;

    try {
      await _service.markRead(id);
      _errorMessage = null;
    } catch (error, stackTrace) {
      debugPrint('InquiryProvider markRead error: $error');
      debugPrintStack(stackTrace: stackTrace);

      inquiry.isRead = false;
      _errorMessage = 'Unable to update the inquiry read status.';
      notifyListeners();
    }
  }

  /// Deletes an inquiry.
  Future<void> delete(String id) async {
    final index = _inquiries.indexWhere((i) => i.id == id);
    if (index == -1) return;

    final inquiry = _inquiries.removeAt(index);
    notifyListeners();

    if (!_useBackend || id.startsWith('local_')) return;

    try {
      await _service.delete(id);
      _errorMessage = null;
    } catch (error, stackTrace) {
      debugPrint('InquiryProvider delete error: $error');
      debugPrintStack(stackTrace: stackTrace);

      _inquiries.insert(index.clamp(0, _inquiries.length), inquiry);

      _errorMessage = 'Unable to delete the inquiry.';
      notifyListeners();
    }
  }

  /// Debug helper for sample inquiries only.
  void simulateReply(String id) {
    final index = _inquiries.indexWhere((i) => i.id == id);
    if (index == -1) return;

    final inquiry = _inquiries[index];

    // Do not simulate a reply for a real Supabase inquiry.
    if (!id.startsWith('local_') && _useBackend) return;

    inquiry.status = InquiryStatus.replied;
    inquiry.reply = 'Hi! Yes, that is available. You are welcome to book a visit this week.';
    inquiry.repliedAt = DateTime.now();
    inquiry.isRead = false;

    notifyListeners();
  }

  void _seed() {
    if (_inquiries.isNotEmpty) return;

    final now = DateTime.now();

    _inquiries.addAll([
      Inquiry(
        id: 'i1',
        dorm: sampleDorms[0],
        subject: 'Room availability',
        message:
            'Hi Ms. Lorna! Is a shared room available for next semester? '
            'I would also like to ask about the house rules.',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      Inquiry(
        id: 'i2',
        dorm: sampleDorms[1],
        subject: 'Price',
        message: 'Is the monthly rate negotiable for two students?',
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
        status: InquiryStatus.replied,
        reply:
            'Yes, we have a shared room available. You are welcome to book '
            'a visit this week.',
        repliedAt: now.subtract(const Duration(days: 1)),
        isRead: false,
      ),
      Inquiry(
        id: 'i3',
        dorm: sampleDorms[2],
        subject: 'House rules',
        message: 'Are visitors allowed in the evening?',
        createdAt: now.subtract(const Duration(days: 5)),
        status: InquiryStatus.replied,
        reply: 'Visitors are allowed until 8 PM in the lobby only.',
        repliedAt: now.subtract(const Duration(days: 5, hours: -2)),
      ),
    ]);
  }
}

/// Shared instance used by the Inquiries screens.
final InquiryProvider inquiryProvider = InquiryProvider();
