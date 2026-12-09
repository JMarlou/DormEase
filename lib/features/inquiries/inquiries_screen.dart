import 'package:dormease/features/notifications/notifications_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dormease/features/visits/visit_status_screen.dart';
import 'package:dormease/providers/visit_provider.dart';
import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/inquiry_model.dart';
import 'package:dormease/core/models/visit_request_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/inquiries/inquiry_detail_screen.dart';
import 'package:dormease/features/inquiries/send_inquiry_screen.dart';
import 'package:dormease/features/widgets/confirm_dialog.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/features/widgets/status_chip.dart';
import 'package:dormease/providers/inquiry_provider.dart';
import 'package:dormease/providers/dorm_provider.dart';

/// Inquiries tab (body only, the bottom nav lives in HomeScreen).
class InquiriesScreen extends StatefulWidget {
  const InquiriesScreen({super.key, this.initialSegment = 0});

  /// 0 opens Inquiries; 1 opens Visits.
  final int initialSegment;

  @override
  State<InquiriesScreen> createState() => _InquiriesScreenState();
}

class _InquiriesScreenState extends State<InquiriesScreen> {
  static const _filters = ['All', 'Awaiting', 'Replied', 'Closed'];

  late int _segment; // 0 = Inquiries, 1 = Visits
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment == 1 ? 1 : 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      inquiryProvider.load();
      visitProvider.load();
    });
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what is coming soon')));
  }

  Future<void> _pickDorm() async {
    await dormProvider.load();
    if (!mounted) return;
    final dorm = await showModalBottomSheet<Dorm>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                'Which dorm do you want to ask?',
                style: AppText.sectionTitle,
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Pick a dorm to send an inquiry.',
                style: AppText.bodyText,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final d in dormProvider.dorms)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 2,
                      ),
                      leading: DormImage(
                        asset: d.imageAsset,
                        width: 48,
                        height: 48,
                      ),
                      title: Text(d.name, style: AppText.cardTitle),
                      subtitle: Text(
                        '${formatMonthlyPrice(d.price)} · ${d.distanceM} m',
                        style: AppText.caption,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(sheetContext).pop(d),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (dorm == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SendInquiryScreen(dorm: dorm)),
    );
  }

  Future<void> _cancelVisit(VisitRequest visit) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Cancel visit request?',
      message: 'Your request to visit ${visit.dorm.name} will be cancelled.',
      confirmLabel: 'Cancel request',
      cancelLabel: 'Keep request',
    );
    if (ok) await visitProvider.cancel(visit.id);
  }

  List<Inquiry> _applyFilter(List<Inquiry> all) {
    return switch (_filter) {
      1 => all.where((i) => i.status == InquiryStatus.awaiting).toList(),
      2 => all.where((i) => i.status == InquiryStatus.replied).toList(),
      3 => all.where((i) => i.status == InquiryStatus.closed).toList(),
      _ => all,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([inquiryProvider, visitProvider]),
      builder: (context, _) {
        return Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.green900,
                onRefresh: () => _segment == 0
                    ? inquiryProvider.load()
                    : visitProvider.load(),
                child: _segment == 0 ? _buildInquiryList() : _buildVisitList(),
              ),
            ),
          ],
        );
      },
    );
  }

  // ---------- Header + segmented switch ----------
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.green100, AppColors.background],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Inquiries',
                          style: AppText.display.copyWith(fontSize: 26),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Questions and visit requests',
                          style: AppText.bodyText,
                        ),
                      ],
                    ),
                  ),
                  _RoundIconButton(
                    icon: Icons.add_rounded,
                    filled: true,
                    onTap: _pickDorm,
                  ),
                  const SizedBox(width: 8),
                  _RoundIconButton(
                    icon: Icons.notifications_none_rounded,
                    onTap: () => openNotifications(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _Segmented(
                index: _segment,
                inquiryBadge: inquiryProvider.unreadCount,
                onChanged: (i) => setState(() => _segment = i),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Inquiries list ----------
  Widget _buildInquiryList() {
    final items = _applyFilter(inquiryProvider.inquiries);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        const _InfoBanner(
          icon: Icons.info_outline_rounded,
          text: 'Owners reply here. This is not a live chat.',
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) => _FilterPill(
              label: _filters[i],
              selected: _filter == i,
              onTap: () => setState(() => _filter = i),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          _EmptyState(
            icon: Icons.mark_email_unread_outlined,
            title: _filter == 0 ? 'No inquiries yet' : 'Nothing here',
            message: _filter == 0
                ? 'Ask an owner about rooms, prices, or house rules.'
                : 'No inquiries match this filter.',
            actionLabel: _filter == 0 ? 'New inquiry' : null,
            onAction: _pickDorm,
          )
        else
          for (final inquiry in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Dismissible(
                key: ValueKey(inquiry.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => showConfirmDialog(
                  context,
                  title: 'Delete inquiry?',
                  message: 'This removes your inquiry to ${inquiry.dorm.name}.',
                  confirmLabel: 'Delete',
                ),
                onDismissed: (_) => inquiryProvider.delete(inquiry.id),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(
                    color: AppColors.fullyOccupiedBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.fullyOccupied,
                  ),
                ),
                child: _InquiryCard(
                  inquiry: inquiry,
                  onTap: () {
                    inquiryProvider.markRead(inquiry.id);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => InquiryDetailScreen(inquiry: inquiry),
                      ),
                    );
                  },
                ),
              ),
            ),
      ],
    );
  }

  // ---------- Visits list ----------
  Widget _buildVisitList() {
    final all = visitProvider.visits;
    final upcoming = all.where((v) => v.isUpcoming).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final past = all.where((v) => !v.isUpcoming).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    Widget card(VisitRequest v) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => VisitStatusScreen(visit: v)),
        ),
        child: _VisitCard(
          visit: v,
          onDirections: () => _soon('Directions'),
          onCancel: () => _cancelVisit(v),
        ),
      ),
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        const _InfoBanner(
          icon: Icons.info_outline_rounded,
          text: 'A visit request is not a room reservation.',
        ),
        const SizedBox(height: 16),
        if (all.isEmpty)
          const _EmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'No visit requests yet',
            message: 'Request a visit from a dorm page to see it here.',
          ),
        if (upcoming.isNotEmpty) ...[
          const _SectionLabel('Upcoming'),
          for (final v in upcoming) card(v),
        ],
        if (past.isNotEmpty) ...[
          const SizedBox(height: 8),
          const _SectionLabel('Past'),
          for (final v in past) card(v),
        ],
      ],
    );
  }
}

// =====================================================================
// Private widgets used only by this screen
// =====================================================================

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: filled ? AppColors.green900 : Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: filled ? Colors.white : AppColors.green900),
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.index,
    required this.onChanged,
    required this.inquiryBadge,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final int inquiryBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: softShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Inquiries',
              badge: inquiryBadge,
              selected: index == 0,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Visits',
              selected: index == 1,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.green900 : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppText.button.copyWith(
                color: selected ? Colors.white : AppColors.green900,
              ),
            ),
            if (badge > 0) ...[
              const SizedBox(width: 7),
              Container(
                width: 19,
                height: 19,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Color.fromRGBO(249, 107, 107, 1),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badge > 99 ? '99+' : '$badge',
                  style: const TextStyle(
                    color: Color.fromARGB(255, 255, 255, 255),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});

  final IconData icon;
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
          Icon(icon, size: 18, color: AppColors.green900),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppText.label.copyWith(height: 1.3)),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.green900 : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.green900 : AppColors.green300,
          ),
        ),
        child: Text(
          label,
          style: AppText.label.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.green900,
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: AppText.cardTitle),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 32),
      child: Column(
        children: [
          Icon(icon, size: 56, color: AppColors.green500),
          const SizedBox(height: 12),
          Text(title, style: AppText.cardTitle, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message, style: AppText.bodyText, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.green900,
                side: const BorderSide(color: AppColors.green300),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _SubjectChip extends StatelessWidget {
  const _SubjectChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.green300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.mail_outline_rounded,
            size: 13,
            color: AppColors.green700,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.green900,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _InquiryCard extends StatelessWidget {
  const _InquiryCard({required this.inquiry, required this.onTap});

  final Inquiry inquiry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reply = inquiry.reply;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DormImage(
                      asset: inquiry.dorm.imageAsset,
                      width: 52,
                      height: 52,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  inquiry.dorm.name,
                                  style: AppText.cardTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (!inquiry.isRead) ...[
                                const SizedBox(width: 6),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.heart,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${inquiry.ownerName} · '
                            '${relativeDay(inquiry.repliedAt ?? inquiry.createdAt)}',
                            style: AppText.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: _SubjectChip(inquiry.subject)),
                    const SizedBox(width: 8),
                    inquiryStatusChip(inquiry.status),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  inquiry.message,
                  style: AppText.bodyText.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (reply != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.green100.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${inquiry.ownerName} replied',
                          style: AppText.label,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reply,
                          style: AppText.bodyText.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({
    required this.visit,
    required this.onDirections,
    required this.onCancel,
  });

  final VisitRequest visit;
  final VoidCallback onDirections;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: softShadow,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.green100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      monthShort(visit.date),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.green700,
                      ),
                    ),
                    Text(
                      '${visit.date.day}',
                      style: const TextStyle(
                        fontFamily: AppText.heading,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.green900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visit.dorm.name,
                      style: AppText.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            visit.timeSlot,
                            style: AppText.caption,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('with ${visit.ownerName}', style: AppText.caption),
                    const SizedBox(height: 8),
                    visitStatusChip(visit.status),
                  ],
                ),
              ),
            ],
          ),
          if (visit.isUpcoming) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDirections,
                    icon: const Icon(Icons.directions_outlined, size: 18),
                    label: const Text('Directions'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.green900,
                      side: const BorderSide(color: AppColors.green300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.fullyOccupied,
                    ),
                    child: const Text('Cancel request'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
