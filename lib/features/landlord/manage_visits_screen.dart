import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/visit_request_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/services/owner_helpers.dart' show kVisitSlots;
import 'package:dormease/features/widgets/confirm_dialog.dart';
import 'package:dormease/features/widgets/status_chip.dart';
import 'package:dormease/services/owner_visit_service.dart';

VisitStatus visitStatusOf(Map<String, dynamic> v) =>
    VisitStatus.values.firstWhere((s) => s.name == v['status'],
        orElse: () => VisitStatus.pending);

/// One visit request with the landlord's actions.
class OwnerVisitCard extends StatelessWidget {
  const OwnerVisitCard({
    super.key,
    required this.visit,
    required this.onAccept,
    required this.onDecline,
    required this.onReschedule,
    this.onComplete,
  });

  final Map<String, dynamic> visit;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onReschedule;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final status = visitStatusOf(visit);
    final dormName = (visit['dorm']?['name'] as String?) ?? 'Dorm';
    final student = (visit['student_name'] as String?) ?? 'Student request';
    final date = DateTime.parse(visit['visit_date'] as String);
    final note = (visit['note'] as String?) ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(dormName, style: AppText.cardTitle)),
              visitStatusChip(status),
            ],
          ),
          const SizedBox(height: 2),
          Text(student, style: AppText.caption),
          const SizedBox(height: 6),
          Text('${formatLongDate(date)} · ${visit['time_slot']}',
              style: AppText.bodyText),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('“$note”', style: AppText.caption),
          ],
          if (status == VisitStatus.pending) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: FilledButton(
                        onPressed: onAccept, child: const Text('Accept'))),
                const SizedBox(width: 8),
                Expanded(
                    child: OutlinedButton(
                        onPressed: onReschedule,
                        child: const Text('Reschedule'))),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.fullyOccupied),
                    child: const Text('Decline'),
                  ),
                ),
              ],
            ),
          ],
          if (status == VisitStatus.rescheduled)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Waiting for the student to respond.',
                  style: AppText.caption),
            ),
          if (status == VisitStatus.confirmed && onComplete != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(
                onPressed: onComplete, child: const Text('Mark as completed')),
          ],
        ],
      ),
    );
  }
}

/// Shared accept / decline / reschedule logic for the dashboard and this screen.
class OwnerVisitActions {
  OwnerVisitActions(this.context, this.service, this.onChanged);

  final BuildContext context;
  final OwnerVisitService service;
  final Future<void> Function() onChanged;

  Future<void> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      await onChanged();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  Future<void> accept(Map<String, dynamic> v) =>
      _run(() => service.accept(v['id'] as String));

  Future<void> complete(Map<String, dynamic> v) =>
      _run(() => service.markCompleted(v['id'] as String));

  Future<void> decline(Map<String, dynamic> v) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Decline this visit?',
      message: 'The student will see the request as declined.',
      confirmLabel: 'Decline',
      cancelLabel: 'Keep',
    );
    if (ok) await _run(() => service.decline(v['id'] as String));
  }

  Future<void> reschedule(Map<String, dynamic> v) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (date == null || !context.mounted) return;
    final slot = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Pick a new time', style: AppText.cardTitle),
            ),
            for (final s in kVisitSlots)
              ListTile(
                title: Text(s),
                onTap: () => Navigator.of(sheet).pop(s),
              ),
          ],
        ),
      ),
    );
    if (slot == null) return;
    await _run(() =>
        service.reschedule(v['id'] as String, date: date, timeSlot: slot));
  }
}

class ManageVisitsScreen extends StatefulWidget {
  const ManageVisitsScreen({super.key});

  @override
  State<ManageVisitsScreen> createState() => _ManageVisitsScreenState();
}

class _ManageVisitsScreenState extends State<ManageVisitsScreen> {
  final _service = OwnerVisitService();
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String? _error;
  int _tab = 0; // 0 Pending, 1 Upcoming, 2 Past

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await _service.fetchForMyDorms();
      if (!mounted) return;
      setState(() {
        _all = rows;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _shown => _all.where((v) {
        final s = visitStatusOf(v);
        return switch (_tab) {
          0 => s == VisitStatus.pending,
          1 => s == VisitStatus.confirmed || s == VisitStatus.rescheduled,
          _ => s == VisitStatus.completed ||
              s == VisitStatus.declined ||
              s == VisitStatus.cancelled,
        };
      }).toList();

  @override
  Widget build(BuildContext context) {
    final actions = OwnerVisitActions(context, _service, _load);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Manage Visits', style: AppText.sectionTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.green900,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final (i, label) in ['Pending', 'Upcoming', 'Past'].indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _tab == i,
                      selectedColor: AppColors.green100,
                      onSelected: (_) => setState(() => _tab = i),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (_error != null)
                          Text(_error!,
                              style: AppText.caption
                                  .copyWith(color: AppColors.fullyOccupied)),
                        if (_shown.isEmpty && _error == null)
                          const Padding(
                            padding: EdgeInsets.only(top: 48),
                            child: Center(
                              child: Text('Nothing here yet.',
                                  style: AppText.bodyText),
                            ),
                          ),
                        for (final v in _shown)
                          OwnerVisitCard(
                            visit: v,
                            onAccept: () => actions.accept(v),
                            onDecline: () => actions.decline(v),
                            onReschedule: () => actions.reschedule(v),
                            onComplete: () => actions.complete(v),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}