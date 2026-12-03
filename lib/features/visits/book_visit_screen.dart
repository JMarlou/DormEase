import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/visits/visit_status_screen.dart';
import 'package:dormease/features/widgets/dorm_summary_card.dart';
import 'package:dormease/providers/visit_provider.dart';

class BookVisitScreen extends StatefulWidget {
  const BookVisitScreen({super.key, required this.dorm});

  final Dorm dorm;

  @override
  State<BookVisitScreen> createState() => _BookVisitScreenState();
}

class _BookVisitScreenState extends State<BookVisitScreen> {
  /// Slot start hours (24h). Each slot is one hour long.
  static const _slotHours = [9, 10, 13, 15, 16];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _noteMax = 200;

  late final List<DateTime> _days;
  late DateTime _selectedDay;
  int? _slotHour;
  final TextEditingController _noteController = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _days = [for (var i = 1; i <= 14; i++) today.add(Duration(days: i))];
    _selectedDay = _days.first;
    // Load after the first frame so listeners are not notified during build.
    WidgetsBinding.instance.addPostFrameCallback((_) => visitProvider.load());
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _startFor(int hour) => DateTime(
      _selectedDay.year, _selectedDay.month, _selectedDay.day, hour);

  /// A slot is taken if you already have an active request for it.
  bool _isTaken(int hour) => visitProvider.visits.any((v) =>
      v.dorm.id == widget.dorm.id &&
      v.isUpcoming &&
      _sameDay(v.start, _selectedDay) &&
      v.start.hour == hour);

  String get _summary {
    final d = _selectedDay;
    final hour = _slotHour;
    final time = hour == null ? 'Pick a time' : formatTimeSlot(_startFor(hour));
    return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year} · $time';
  }

  Future<void> _send() async {
    final hour = _slotHour;
    if (hour == null) return;

    FocusScope.of(context).unfocus();
    setState(() => _sending = true);

    final visit = await visitProvider.request(
      dorm: widget.dorm,
      start: _startFor(hour),
      note: _noteController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _sending = false);

    if (visit == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Could not send your request. Please try again.'),
        ));
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => VisitStatusScreen(visit: visit)),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color),
      );

  @override
  Widget build(BuildContext context) {
    final dorm = widget.dorm;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.green900,
        title: Text('Book a visit',
            style: AppText.cardTitle.copyWith(fontSize: 18)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DormSummaryCard(dorm: dorm),
                  const SizedBox(height: 16),
                  const _InfoBanner(
                    text: 'A visit request is not a room reservation.',
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'MEET YOUR NEXT HOME',
                    style: AppText.label.copyWith(
                      color: AppColors.green700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('See it for yourself',
                      style: AppText.display.copyWith(fontSize: 24)),
                  const SizedBox(height: 6),
                  Text(
                    'Choose a schedule. ${dorm.ownerName} will confirm your request.',
                    style: AppText.bodyText,
                  ),
                  const SizedBox(height: 20),
                  const Text('Select date', style: AppText.cardTitle),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 84,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _days.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final day = _days[i];
                        return _DayChip(
                          weekday: _weekdays[day.weekday - 1],
                          day: '${day.day}',
                          month: _months[day.month - 1],
                          selected: _sameDay(day, _selectedDay),
                          onTap: () => setState(() {
                            _selectedDay = day;
                            final current = _slotHour;
                            if (current != null && _isTaken(current)) {
                              _slotHour = null;
                            }
                          }),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Select time', style: AppText.cardTitle),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final h in _slotHours)
                        _SlotChip(
                          label: formatTimeSlot(_startFor(h)),
                          selected: _slotHour == h,
                          enabled: !_isTaken(h),
                          onTap: () => setState(() => _slotHour = h),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _noteController,
                    maxLength: _noteMax,
                    minLines: 3,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Note for ${dorm.ownerName} (optional)',
                      hintText: 'e.g. I would like to see the shared room',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: _border(AppColors.green300),
                      focusedBorder: _border(AppColors.green900),
                      labelStyle: AppText.bodyText,
                      floatingLabelStyle: const TextStyle(
                        color: AppColors.green900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.green100.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event_available_rounded,
                            color: AppColors.green900),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _summary,
                            style: AppText.label.copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 12,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _slotHour != null && !_sending ? _send : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green900,
                    disabledBackgroundColor: AppColors.green100,
                    disabledForegroundColor: AppColors.green700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.green900,
                          ),
                        )
                      : const Text('Request visit', style: AppText.button),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.green100.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded,
              size: 18, color: AppColors.green900),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppText.label.copyWith(height: 1.3)),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.weekday,
    required this.day,
    required this.month,
    required this.selected,
    required this.onTap,
  });

  final String weekday;
  final String day;
  final String month;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.green900;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 60,
        decoration: BoxDecoration(
          color: selected ? AppColors.green900 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.green900 : AppColors.green300,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(weekday,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w500, color: fg)),
            const SizedBox(height: 2),
            Text(day,
                style: TextStyle(
                  fontFamily: AppText.heading,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: fg,
                )),
            const SizedBox(height: 2),
            Text(month, style: TextStyle(fontSize: 11, color: fg)),
          ],
        ),
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = !enabled
        ? const Color(0xFFE9ECE8)
        : selected
            ? AppColors.green900
            : Colors.white;
    final fg = !enabled
        ? AppColors.textSecondary
        : selected
            ? Colors.white
            : AppColors.green900;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected && enabled ? AppColors.green900 : AppColors.green300,
          ),
        ),
        child: Text(
          enabled ? label : '$label · requested',
          style: AppText.label.copyWith(
            fontWeight: FontWeight.w600,
            color: fg,
            decoration: enabled ? null : TextDecoration.lineThrough,
          ),
        ),
      ),
    );
  }
}