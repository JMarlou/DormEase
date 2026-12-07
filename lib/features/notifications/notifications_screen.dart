import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/notification_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/providers/notification_provider.dart';

/// Called when a notification is tapped (lets Home switch tabs).
typedef NotificationOpenHandler = void Function(NotificationCategory category);

void openNotifications(
  BuildContext context, {
  NotificationOpenHandler? onOpen,
}) {
  notificationProvider.load();
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NotificationsScreen(onOpen: onOpen),
    ),
  );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.onOpen});

  final NotificationOpenHandler? onOpen;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _filters = ['All', 'Inquiries', 'Visits', 'Listings'];

  int _filter = 0;

  List<AppNotification> _applyFilter(List<AppNotification> all) {
    return switch (_filter) {
      1 => all
          .where((n) => n.category == NotificationCategory.inquiries)
          .toList(),
      2 => all.where((n) => n.category == NotificationCategory.visits).toList(),
      3 => all
          .where((n) => n.category == NotificationCategory.listings)
          .toList(),
      _ => all,
    };
  }

  Map<String, List<AppNotification>> _group(List<AppNotification> items) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final groups = <String, List<AppNotification>>{
      'Today': [],
      'Yesterday': [],
      'Earlier': [],
    };
    for (final n in items) {
      final day = DateTime(n.createdAt.year, n.createdAt.month, n.createdAt.day);
      final diff = today.difference(day).inDays;
      final key = diff <= 0
          ? 'Today'
          : diff == 1
              ? 'Yesterday'
              : 'Earlier';
      groups[key]!.add(n);
    }
    return groups;
  }

  void _handleTap(AppNotification n) {
    notificationProvider.markRead(n.id);
    final open = widget.onOpen;
    if (open != null) {
      Navigator.of(context).pop();
      open(n.category);
    }
  }

  void _remove(AppNotification n) {
    final removed = notificationProvider.remove(n.id);
    if (removed == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Notification removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => notificationProvider.restore(removed),
          ),
        ),
      );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _SettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.green900,
        title: Text('Notifications',
            style: AppText.cardTitle.copyWith(fontSize: 18)),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: notificationProvider,
        builder: (context, _) {
          final unread = notificationProvider.unreadCount;
          final groups = _group(_applyFilter(notificationProvider.notifications));
          final isEmpty = groups.values.every((g) => g.isEmpty);

          return RefreshIndicator(
            color: AppColors.green900,
            onRefresh: notificationProvider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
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
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        unread > 0 ? '$unread unread' : 'You are all caught up',
                        style: AppText.caption,
                      ),
                    ),
                    if (unread > 0)
                      TextButton(
                        onPressed: notificationProvider.markAllRead,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.green700,
                        ),
                        child: const Text('Mark all as read'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (isEmpty)
                  _EmptyState(filtered: _filter != 0)
                else
                  for (final entry in groups.entries)
                    if (entry.value.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(entry.key, style: AppText.cardTitle),
                      ),
                      for (final n in entry.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Dismissible(
                            key: ValueKey(n.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _remove(n),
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
                            child: _NotificationTile(
                              notification: n,
                              onTap: () => _handleTap(n),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                    ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// =====================================================================
// Private helpers and widgets
// =====================================================================

String _timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  return relativeDay(time);
}

({IconData icon, Color bg, Color fg}) _styleFor(NotificationType type) {
  return switch (type) {
    NotificationType.visitConfirmed => (
        icon: Icons.event_available_rounded,
        bg: AppColors.green100,
        fg: AppColors.green900,
      ),
    NotificationType.visitUpdate => (
        icon: Icons.event_repeat_rounded,
        bg: const Color(0xFFDDEAF8),
        fg: const Color(0xFF1F5E9C),
      ),
    NotificationType.visitReminder => (
        icon: Icons.alarm_rounded,
        bg: AppColors.almostFullBg,
        fg: AppColors.almostFull,
      ),
    NotificationType.newVisitRequest => (
        icon: Icons.edit_calendar_rounded,
        bg: AppColors.green100,
        fg: AppColors.green700,
      ),
    NotificationType.inquiryReply => (
        icon: Icons.chat_bubble_rounded,
        bg: const Color(0xFFDDEAF8),
        fg: const Color(0xFF1F5E9C),
      ),
    NotificationType.inquirySent => (
        icon: Icons.check_circle_rounded,
        bg: AppColors.availableBg,
        fg: AppColors.available,
      ),
    NotificationType.newInquiry => (
        icon: Icons.mark_email_unread_rounded,
        bg: AppColors.green100,
        fg: AppColors.green700,
      ),
    NotificationType.newListing => (
        icon: Icons.apartment_rounded,
        bg: AppColors.green100,
        fg: AppColors.green700,
      ),
    NotificationType.general => (
        icon: Icons.notifications_rounded,
        bg: const Color(0xFFE9ECE8),
        fg: AppColors.textSecondary,
      ),
  };
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(notification.type);
    final unread = !notification.isRead;

    return Container(
      decoration: BoxDecoration(
        color: unread
            ? AppColors.green100.withValues(alpha: 0.45)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: unread ? Border.all(color: AppColors.green300) : null,
        boxShadow: unread ? null : softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: style.bg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, color: style.fg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: AppText.cardTitle.copyWith(fontSize: 14),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: 8),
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
                        notification.body,
                        style: AppText.bodyText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(_timeAgo(notification.createdAt),
                          style: AppText.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.notifications_none_rounded,
              size: 56, color: AppColors.green500),
          const SizedBox(height: 12),
          Text(
            filtered ? 'Nothing here' : 'No notifications yet',
            style: AppText.cardTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            filtered
                ? 'No notifications match this filter.'
                : 'Updates about your inquiries, visits, and new listings will show up here.',
            style: AppText.bodyText,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: notificationProvider,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Notification settings', style: AppText.sectionTitle),
              SizedBox(height: 4),
              Text('Choose what you want to hear about.',
                  style: AppText.bodyText),
              SizedBox(height: 8),
              _SettingRow(
                title: 'Inquiry replies',
                subtitle: 'When an owner answers your inquiry',
                category: NotificationCategory.inquiries,
              ),
              _SettingRow(
                title: 'Visit updates and reminders',
                subtitle: 'Confirmations, new times, and reminders',
                category: NotificationCategory.visits,
              ),
              _SettingRow(
                title: 'New listings',
                subtitle: 'Dorms that just became available near campus',
                category: NotificationCategory.listings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.subtitle,
    required this.category,
  });

  final String title;
  final String subtitle;
  final NotificationCategory category;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: AppText.cardTitle.copyWith(fontSize: 15)),
      subtitle: Text(subtitle, style: AppText.caption),
      value: notificationProvider.isEnabled(category),
      onChanged: (value) => notificationProvider.setEnabled(category, value),
    );
  }
}