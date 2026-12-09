import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'package:dormease/core/utils/helpers.dart';

/// Shared helpers for the landlord (Member 4) services and screens.

const String kPhotosBucket = 'dorm-photos';

/// Visit slot start hours (24h). Must match the slots in book_visit_screen.dart.
const List<int> kVisitSlotHours = [9, 10, 13, 15, 16];

/// '9:00 AM – 10:00 AM', ... for the reschedule picker.
final List<String> kVisitSlots = [
  for (final h in kVisitSlotHours) formatTimeSlot(DateTime(2000, 1, 1, h)),
];

/// 'YYYY-MM-DD' (no timezone shift).
String visitDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// date + '10:00 AM – 11:00 AM' -> DateTime (local) for requested/proposed_date.
DateTime visitDateTime(DateTime date, String slot) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)').firstMatch(slot);
  if (m == null) return DateTime(date.year, date.month, date.day, 9);
  var h = int.parse(m[1]!) % 12;
  if (m[3] == 'PM') h += 12;
  return DateTime(date.year, date.month, date.day, h, int.parse(m[2]!));
}

/// Turns a visit_requests row into the shape the landlord screens use:
/// approved -> confirmed, pending + proposed_date -> rescheduled,
/// plus visit_date, time_slot and note.
Map<String, dynamic> normalizeVisit(Map<String, dynamic> r) {
  final proposed = r['proposed_date'] as String?;
  final raw = r['status'] as String;
  final when =
      DateTime.parse(proposed ?? r['requested_date'] as String).toLocal();
  final status = switch (raw) {
    'approved' => 'confirmed',
    'pending' when proposed != null => 'rescheduled',
    _ => raw,
  };
  return {
    ...r,
    'status': status,
    'visit_date': visitDate(when),
    'time_slot': formatTimeSlot(when),
    'note': (r['message'] as String?) ?? '',
  };
}

/// Reads profiles (read-only) and adds 'student_name' when readable.
Future<List<Map<String, dynamic>>> attachStudentNames(
  SupabaseClient db,
  List<Map<String, dynamic>> rows,
) async {
  final ids =
      rows.map((r) => r['student_id']).whereType<String>().toSet().toList();
  if (ids.isEmpty) return rows;
  try {
    final profiles =
        await db.from('profiles').select('id, full_name').inFilter('id', ids);
    final names = {
      for (final p in profiles) p['id'] as String: p['full_name'] as String?,
    };
    return [
      for (final r in rows) {...r, 'student_name': names[r['student_id']]},
    ];
  } catch (_) {
    return rows;
  }
}