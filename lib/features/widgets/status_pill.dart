import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/models/dorm_model.dart';

/// Small auto-width pill with a colored dot.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final DormStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      DormStatus.available => (
          AppColors.availableBg,
          AppColors.available,
          'Available'
        ),
      DormStatus.almostFull => (
          AppColors.almostFullBg,
          AppColors.almostFull,
          'Almost Full'
        ),
      DormStatus.fullyOccupied => (
          AppColors.fullyOccupiedBg,
          AppColors.fullyOccupied,
          'Fully Occupied'
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}