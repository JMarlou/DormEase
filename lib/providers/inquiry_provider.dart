import 'package:flutter/foundation.dart';

import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/inquiry_model.dart';

/// In-memory store with sample data (no packages needed).
/// Visit requests live in VisitProvider now.
/// TODO: replace with Supabase once the group agrees on the inquiries schema.
class InquiryProvider extends ChangeNotifier {
  InquiryProvider() {
    _seed();
  }

  final List<Inquiry> _inquiries = [];

  List<Inquiry> get inquiries => List.unmodifiable(_inquiries);
  int get unreadCount => _inquiries.where((i) => !i.isRead).length;

  Inquiry add({
    required Dorm dorm,
    required String subject,
    required String message,
  }) {
    final now = DateTime.now();
    final inquiry = Inquiry(
      id: 'i${now.microsecondsSinceEpoch}',
      dorm: dorm,
      subject: subject,
      message: message,
      createdAt: now,
    );
    _inquiries.insert(0, inquiry);
    notifyListeners();
    return inquiry;
  }

  void markRead(String id) {
    final index = _inquiries.indexWhere((i) => i.id == id);
    if (index == -1 || _inquiries[index].isRead) return;
    _inquiries[index].isRead = true;
    notifyListeners();
  }

  void delete(String id) {
    _inquiries.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  /// Debug helper: pretend the owner answered.
  void simulateReply(String id) {
    final index = _inquiries.indexWhere((i) => i.id == id);
    if (index == -1) return;
    final inquiry = _inquiries[index];
    inquiry.status = InquiryStatus.replied;
    inquiry.reply =
        'Hi! Yes, that is available. You are welcome to book a visit this week.';
    inquiry.repliedAt = DateTime.now();
    inquiry.isRead = false;
    notifyListeners();
  }

  void _seed() {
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

/// One shared instance for now.
final InquiryProvider inquiryProvider = InquiryProvider();