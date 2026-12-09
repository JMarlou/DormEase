const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// 3500 -> ₱3,500
String formatPeso(int amount) {
  final s = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
    buffer.write(s[i]);
  }
  return '₱$buffer';
}

/// Shown instead of ₱0 when a room or dorm has no usable price yet.
const String kPriceUnavailable = 'Price unavailable';

/// 3500 -> '₱3,500 / month'; 0 (or missing) -> 'Price unavailable'.
String formatMonthlyPrice(int amount) =>
    amount > 0 ? '${formatPeso(amount)} / month' : kPriceUnavailable;

/// Today / Yesterday / Nov 26
String relativeDay(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${_months[date.month - 1]} ${date.day}';
}

/// Sat, 28 Nov 2026
String formatLongDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

/// NOV
String monthShort(DateTime d) => _months[d.month - 1].toUpperCase();

String _clock(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  final period = t.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

/// 10:00 AM – 11:00 AM (a one-hour slot starting at [start])
String formatTimeSlot(DateTime start) =>
    '${_clock(start)} – ${_clock(start.add(const Duration(hours: 1)))}';