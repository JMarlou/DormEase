import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/utils/helpers.dart';

/// App-level statuses. The database stores: pending, approved, declined,
/// cancelled, completed. approved = confirmed, and a pending request with a
/// proposed time = rescheduled.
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
    required this.start,
    this.note = '',
    this.status = VisitStatus.pending,
    this.proposedStart,
    this.createdAt,
  });

  final String id;
  final Dorm dorm;
  final String note;
  final DateTime? createdAt;

  /// Start of the one-hour visit slot (local time).
  DateTime start;
  VisitStatus status;

  /// Set when the owner suggests a new time.
  DateTime? proposedStart;

  DateTime get date => DateTime(start.year, start.month, start.day);
  String get timeSlot => formatTimeSlot(start);

  DateTime? get proposedDate {
    final p = proposedStart;
    return p == null ? null : DateTime(p.year, p.month, p.day);
  }

  String? get proposedTimeSlot {
    final p = proposedStart;
    return p == null ? null : formatTimeSlot(p);
  }

  String get ownerName => dorm.ownerName;

  bool get isUpcoming =>
      status == VisitStatus.pending ||
      status == VisitStatus.confirmed ||
      status == VisitStatus.rescheduled;
}