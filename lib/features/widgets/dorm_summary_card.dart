import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/features/widgets/status_pill.dart';

/// Compact dorm info card used at the top of inquiry / visit screens.
class DormSummaryCard extends StatelessWidget {
  const DormSummaryCard({super.key, required this.dorm});

  final Dorm dorm;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: softShadow,
      ),
      child: Row(
        children: [
          DormImage(asset: dorm.imageAsset, width: 76, height: 76),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dorm.name,
                    style: AppText.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: dorm.hasPrice
                            ? formatPeso(dorm.price)
                            : kPriceUnavailable,
                        style: AppText.price.copyWith(fontSize: 16),
                      ),
                      if (dorm.hasPrice)
                        const TextSpan(
                          text: ' / month',
                          style: AppText.caption,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 15, color: AppColors.star),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        '${dorm.rating} · ${dorm.distanceM} m from campus',
                        style: AppText.caption,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                StatusPill(status: dorm.status),
              ],
            ),
          ),
        ],
      ),
    );
  }
}