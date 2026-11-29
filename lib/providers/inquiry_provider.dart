import 'package:flutter/foundation.dart';

import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/inquiry_model.dart';
import 'package:dormease/core/models/visit_request_model.dart';
import 'package:dormease/core/models/notification_model.dart';
import 'package:dormease/providers/notification_provider.dart';

/// In-memory store with sample data (no packages needed).
/// TODO: replace with Firebase/Supabase + Provider/Riverpod later.
class InquiryProvider extends ChangeNotifier {
  InquiryProvider() {
    _seed();
  }

  final List<Inquiry> _inquiries = [];
  final List<VisitRequest> _visits = [];

  List<Inquiry> get inquiries => List.unmodifiable(_inquiries);
  List<VisitRequest> get visits => List.unmodifiable(_visits);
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

        notificationProvider.add(
      type: NotificationType.inquirySent,
      title: 'Your inquiry was sent',
      body: '${dorm.name} · $subject',
    );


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

  void cancelVisit(String id) {
    final index = _visits.indexWhere((v) => v.id == id);
    if (index == -1) return;
    _visits[index].status = VisitStatus.cancelled;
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

        notificationProvider.add(
      type: NotificationType.inquiryReply,
      title: '${inquiry.ownerName} replied to your inquiry',
      body: inquiry.dorm.name,
    );

  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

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

    _visits.addAll([
      VisitRequest(
        id: 'v1',
        dorm: sampleDorms[0],
        date: today.add(const Duration(days: 1)),
        timeSlot: '10:00 AM – 11:00 AM',
        note: 'I would like to see the shared room.',
      ),
      VisitRequest(
        id: 'v2',
        dorm: sampleDorms[3],
        date: today.add(const Duration(days: 3)),
        timeSlot: '2:00 PM – 3:00 PM',
        status: VisitStatus.confirmed,
      ),
      VisitRequest(
        id: 'v3',
        dorm: sampleDorms[1],
        date: today.subtract(const Duration(days: 4)),
        timeSlot: '9:00 AM – 10:00 AM',
        status: VisitStatus.completed,
      ),
    ]);
  }
}

/// One shared instance for now.
final InquiryProvider inquiryProvider = InquiryProvider();