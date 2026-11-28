import 'package:dormease/core/models/dorm_model.dart';

enum VisitStatus {
  pending,
  confirmed,
  rescheduled,
  declined,
  completed,
  cancelled,
}

class VisitRequest {
  VisitRequest({
    required this.id,
    required this.dorm,
    required this.date,
    required this.timeSlot,
    this.note = '',
    this.status = VisitStatus.pending,
  });

  final String id;
  final Dorm dorm;
  final DateTime date;
  final String timeSlot; // e.g. '10:00 AM – 11:00 AM'
  final String note;

  VisitStatus status;

  String get ownerName => dorm.ownerName;

  bool get isUpcoming =>
      status == VisitStatus.pending ||
      status == VisitStatus.confirmed ||
      status == VisitStatus.rescheduled;
}