import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/models/inquiry_model.dart';
import 'package:dormease/core/models/visit_request_model.dart';

/// Small pill with an icon and a short label.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

const _grayBg = Color(0xFFE9ECE8);
const _blueBg = Color(0xFFDDEAF8);
const _blue = Color(0xFF1F5E9C);

StatusChip inquiryStatusChip(InquiryStatus status) => switch (status) {
      InquiryStatus.awaiting => const StatusChip(
          label: 'Awaiting reply',
          icon: Icons.schedule_rounded,
          background: AppColors.almostFullBg,
          foreground: AppColors.almostFull,
        ),
      InquiryStatus.replied => const StatusChip(
          label: 'Replied',
          icon: Icons.check_circle_outline_rounded,
          background: AppColors.availableBg,
          foreground: AppColors.available,
        ),
      InquiryStatus.closed => const StatusChip(
          label: 'Closed',
          icon: Icons.lock_outline_rounded,
          background: _grayBg,
          foreground: AppColors.textSecondary,
        ),
    };

StatusChip visitStatusChip(VisitStatus status) => switch (status) {
      VisitStatus.pending => const StatusChip(
          label: 'Pending',
          icon: Icons.schedule_rounded,
          background: AppColors.almostFullBg,
          foreground: AppColors.almostFull,
        ),
      VisitStatus.confirmed => const StatusChip(
          label: 'Confirmed',
          icon: Icons.check_circle_outline_rounded,
          background: AppColors.availableBg,
          foreground: AppColors.available,
        ),
      VisitStatus.rescheduled => const StatusChip(
          label: 'New time proposed',
          icon: Icons.event_repeat_rounded,
          background: _blueBg,
          foreground: _blue,
        ),
      VisitStatus.declined => const StatusChip(
          label: 'Declined',
          icon: Icons.highlight_off_rounded,
          background: AppColors.fullyOccupiedBg,
          foreground: AppColors.fullyOccupied,
        ),
      VisitStatus.completed => const StatusChip(
          label: 'Completed',
          icon: Icons.done_all_rounded,
          background: _grayBg,
          foreground: AppColors.textSecondary,
        ),
      VisitStatus.cancelled => const StatusChip(
          label: 'Cancelled',
          icon: Icons.block_rounded,
          background: _grayBg,
          foreground: AppColors.textSecondary,
        ),
    };