import 'package:dormease/core/models/dorm_model.dart';

enum InquiryStatus { awaiting, replied, closed }

class Inquiry {
  Inquiry({
    required this.id,
    required this.dorm,
    required this.subject,
    required this.message,
    required this.createdAt,
    this.status = InquiryStatus.awaiting,
    this.reply,
    this.repliedAt,
    this.isRead = true,
  });

  final String id;

  /// Later: store only dormId and look the dorm up.
  final Dorm dorm;
  final String subject;
  final String message;
  final DateTime createdAt;

  InquiryStatus status;
  String? reply;
  DateTime? repliedAt;
  bool isRead;

  String get ownerName => dorm.ownerName;
}