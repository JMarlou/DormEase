import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/visit_request_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/widgets/confirm_dialog.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/features/widgets/dorm_summary_card.dart';
import 'package:dormease/providers/visit_provider.dart';

const _grayBg = Color(0xFFE9ECE8);
const _blueBg = Color(0xFFDDEAF8);
const _blue = Color(0xFF1F5E9C);

enum _StepState { done, current, upcoming, failed }

class _StepData {
  const _StepData(this.title, this.subtitle, this.state);

  final String title;
  final String subtitle;
  final _StepState state;
}

class VisitStatusScreen extends StatelessWidget {
  const VisitStatusScreen({super.key, required this.visit});

  final VisitRequest visit;

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _cancel(BuildContext context, VisitRequest v) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Cancel visit request?',
      message: 'Your request to visit ${v.dorm.name} will be cancelled.',
      confirmLabel: 'Cancel request',
      cancelLabel: 'Keep request',
    );
    if (!ok) return;
    final done = await visitProvider.cancel(v.id);
    if (!done && context.mounted) {
      _snack(context, 'Could not cancel. Please try again.');
    }
  }

  Future<void> _accept(BuildContext context, VisitRequest v) async {
    final done = await visitProvider.acceptProposal(v.id);
    if (!context.mounted) return;
    _snack(context, done ? 'New time confirmed' : 'Could not confirm. Please try again.');
  }

  Future<void> _copyNumber(BuildContext context, String phone) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (!context.mounted) return;
    _snack(context, 'Number copied');
  }

  ({String title, String subtitle, IconData icon, Color bg, Color fg}) _header(
      VisitRequest v) {
    return switch (v.status) {
      VisitStatus.pending => (
          title: 'Visit request sent',
          subtitle: 'Awaiting owner confirmation',
          icon: Icons.event_note_rounded,
          bg: AppColors.green100,
          fg: AppColors.green900,
        ),
      VisitStatus.confirmed => (
          title: 'Visit confirmed',
          subtitle: 'See you on the day!',
          icon: Icons.event_available_rounded,
          bg: AppColors.availableBg,
          fg: AppColors.available,
        ),
      VisitStatus.rescheduled => (
          title: 'New time proposed',
          subtitle: '${v.ownerName} suggested a different schedule',
          icon: Icons.event_repeat_rounded,
          bg: _blueBg,
          fg: _blue,
        ),
      VisitStatus.declined => (
          title: 'Request declined',
          subtitle: 'You can pick another date or dorm',
          icon: Icons.event_busy_rounded,
          bg: AppColors.fullyOccupiedBg,
          fg: AppColors.fullyOccupied,
        ),
      VisitStatus.completed => (
          title: 'Visit completed',
          subtitle: 'Thanks for visiting!',
          icon: Icons.done_all_rounded,
          bg: _grayBg,
          fg: AppColors.textSecondary,
        ),
      VisitStatus.cancelled => (
          title: 'Request cancelled',
          subtitle: 'This request was cancelled',
          icon: Icons.block_rounded,
          bg: _grayBg,
          fg: AppColors.textSecondary,
        ),
    };
  }

  List<_StepData> _steps(VisitRequest v) {
    final created = v.createdAt;
    final first = _StepData(
      'Request sent',
      created == null
          ? 'Your request reached ${v.ownerName}'
          : 'Sent ${relativeDay(created)}',
      _StepState.done,
    );

    final second = switch (v.status) {
      VisitStatus.pending => _StepData(
          'Owner confirmation',
          '${v.ownerName} is reviewing your schedule.',
          _StepState.current,
        ),
      VisitStatus.rescheduled => const _StepData(
          'Owner confirmation',
          'A new time was proposed. Please respond.',
          _StepState.current,
        ),
      VisitStatus.confirmed || VisitStatus.completed => _StepData(
          'Owner confirmation',
          'Confirmed by ${v.ownerName}',
          _StepState.done,
        ),
      VisitStatus.declined => _StepData(
          'Owner confirmation',
          'Declined by ${v.ownerName}',
          _StepState.failed,
        ),
      VisitStatus.cancelled => const _StepData(
          'Owner confirmation',
          'Cancelled by you',
          _StepState.failed,
        ),
    };

    final thirdState = switch (v.status) {
      VisitStatus.completed => _StepState.done,
      VisitStatus.confirmed => _StepState.current,
      _ => _StepState.upcoming,
    };
    final third = _StepData(
      'Visit the property',
      '${formatLongDate(v.date)} · ${v.timeSlot}',
      thirdState,
    );

    return [first, second, third];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.green900,
        title: Text('Visit status',
            style: AppText.cardTitle.copyWith(fontSize: 18)),
      ),
      body: ListenableBuilder(
        listenable: visitProvider,
        builder: (context, _) {
          final v = visitProvider.visits
              .firstWhere((x) => x.id == visit.id, orElse: () => visit);
          final header = _header(v);
          final proposedDate = v.proposedDate;
          final proposedSlot = v.proposedTimeSlot;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              // ----- Status card -----
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: header.bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(header.icon, size: 28, color: header.fg),
                    const SizedBox(height: 10),
                    Text(header.title,
                        style: AppText.sectionTitle.copyWith(color: header.fg)),
                    const SizedBox(height: 4),
                    Text('${v.dorm.name} · ${v.ownerName}',
                        style: AppText.cardTitle.copyWith(fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('${formatLongDate(v.date)}\n${v.timeSlot}',
                        style: AppText.bodyText
                            .copyWith(color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    Text(header.subtitle,
                        style: AppText.label.copyWith(color: header.fg)),
                  ],
                ),
              ),

              // ----- Owner proposed a new time -----
              if (v.status == VisitStatus.rescheduled &&
                  proposedDate != null &&
                  proposedSlot != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _blue.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${v.ownerName} proposed',
                          style: AppText.label.copyWith(color: _blue)),
                      const SizedBox(height: 4),
                      Text(formatLongDate(proposedDate),
                          style: AppText.cardTitle),
                      Text(proposedSlot, style: AppText.bodyText),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _accept(context, v),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.green900,
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Accept new time'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _cancel(context, v),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.fullyOccupied,
                                side: const BorderSide(
                                    color: AppColors.fullyOccupiedBg),
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Decline'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              // ----- Progress -----
              const SizedBox(height: 24),
              const Text('Progress', style: AppText.sectionTitle),
              const SizedBox(height: 14),
              _Stepper(steps: _steps(v)),

              if (v.note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: softShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your note', style: AppText.label),
                      const SizedBox(height: 4),
                      Text(v.note, style: AppText.bodyText),
                    ],
                  ),
                ),
              ],

              // ----- Dorm and owner -----
              const SizedBox(height: 16),
              DormSummaryCard(dorm: v.dorm),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: softShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.green100,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_rounded,
                          color: AppColors.green900),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v.ownerName, style: AppText.cardTitle),
                          Text(
                            v.dorm.ownerPhone.isEmpty
                                ? 'No number listed'
                                : v.dorm.ownerPhone,
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    if (v.dorm.ownerPhone.isNotEmpty)
                      IconButton(
                        tooltip: 'Copy number',
                        onPressed: () =>
                            _copyNumber(context, v.dorm.ownerPhone),
                        icon: const Icon(Icons.copy_rounded,
                            color: AppColors.green900),
                      ),
                  ],
                ),
              ),

              // ----- Actions -----
              if (v.isUpcoming) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _snack(context, 'Directions is coming soon'),
                        icon: const Icon(Icons.directions_outlined, size: 18),
                        label: const Text('Directions'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.green900,
                          side: const BorderSide(color: AppColors.green300),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton(
                        onPressed: () => _cancel(context, v),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.fullyOccupied,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Cancel request'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.steps});

  final List<_StepData> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(data: steps[i], isLast: i == steps.length - 1),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.data, required this.isLast});

  final _StepData data;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final (icon, fg, bg) = switch (data.state) {
      _StepState.done => (
          Icons.check_rounded,
          Colors.white,
          AppColors.green900,
        ),
      _StepState.current => (
          Icons.schedule_rounded,
          AppColors.green900,
          AppColors.green100,
        ),
      _StepState.upcoming => (
          Icons.circle_outlined,
          AppColors.textSecondary,
          _grayBg,
        ),
      _StepState.failed => (
          Icons.close_rounded,
          AppColors.fullyOccupied,
          AppColors.fullyOccupiedBg,
        ),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                  child: Icon(icon, size: 18, color: fg),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: data.state == _StepState.done
                          ? AppColors.green900
                          : AppColors.green300,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.title,
                      style: AppText.cardTitle.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(data.subtitle, style: AppText.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}