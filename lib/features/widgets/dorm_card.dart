import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/widgets/status_pill.dart';

const List<BoxShadow> softShadow = [
  BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
];

IconData amenityIcon(String key) => switch (key) {
      'wifi' => Icons.wifi_rounded,
      'ac' => Icons.ac_unit_rounded,
      'bath' => Icons.shower_outlined,
      'laundry' => Icons.local_laundry_service_outlined,
      'security' => Icons.shield_outlined,
      'kitchen' => Icons.kitchen_outlined,
      _ => Icons.check_circle_outline_rounded,
    };

/// Dorm photo. Shows a green placeholder if the image file is missing.
class DormImage extends StatelessWidget {
  const DormImage({
    super.key,
    this.asset,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  final String? asset;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: asset == null
            ? const _ImagePlaceholder()
            : Image.asset(
                asset!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const _ImagePlaceholder(),
              ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.green100, AppColors.green300],
          ),
        ),
        child: Center(
          child: Icon(Icons.apartment_rounded,
              size: 36, color: AppColors.green700),
        ),
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
    this.size = 34,
  });

  final bool isFavorite;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
        ),
        child: Icon(
          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: size * 0.55,
          color: isFavorite ? AppColors.heart : AppColors.green900,
        ),
      ),
    );
  }
}

class _PriceText extends StatelessWidget {
  const _PriceText(this.price);
  final int price;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: formatPeso(price), style: AppText.price),
          const TextSpan(text: ' / month', style: AppText.caption),
        ],
      ),
    );
  }
}

class _RatingWalkRow extends StatelessWidget {
  const _RatingWalkRow(this.dorm);
  final Dorm dorm;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star_rounded, size: 16, color: AppColors.star),
        const SizedBox(width: 3),
        Text('${dorm.rating} (${dorm.reviewCount})', style: AppText.caption),
        Flexible(
          child: Text(
            '  ·  ${dorm.walkMinutes} min walk',
            style: AppText.caption,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _AmenityIcons extends StatelessWidget {
  const _AmenityIcons(this.amenities, {this.max = 3});
  final List<String> amenities;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in amenities.take(max))
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Icon(amenityIcon(a), size: 16, color: AppColors.green700),
          ),
      ],
    );
  }
}

/// Large card for horizontal "Popular near you" lists.
class FeaturedDormCard extends StatelessWidget {
  const FeaturedDormCard({
    super.key,
    required this.dorm,
    required this.isFavorite,
    required this.onFavorite,
    this.onTap,
    this.width = 250,
  });

  final Dorm dorm;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback? onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final showRoomsLeft =
        dorm.status == DormStatus.almostFull && dorm.roomsLeft > 0;

    return Container(
      width: width,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  DormImage(
                    asset: dorm.imageAsset,
                    height: 130,
                    width: double.infinity,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: FavoriteButton(
                        isFavorite: isFavorite, onTap: onFavorite),
                  ),
                  if (showRoomsLeft)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.green900,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${dorm.roomsLeft} room${dorm.roomsLeft == 1 ? '' : 's'} left',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dorm.name,
                        style: AppText.cardTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    _PriceText(dorm.price),
                    const SizedBox(height: 4),
                    _RatingWalkRow(dorm),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        StatusPill(status: dorm.status),
                        const Spacer(),
                        _AmenityIcons(dorm.amenities),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal card for vertical "Nearby listings" lists.
class DormCard extends StatelessWidget {
  const DormCard({
    super.key,
    required this.dorm,
    required this.isFavorite,
    required this.onFavorite,
    this.onTap,
  });

  final Dorm dorm;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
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
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DormImage(asset: dorm.imageAsset, width: 96, height: 104),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(dorm.name,
                                style: AppText.cardTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          FavoriteButton(
                            isFavorite: isFavorite,
                            onTap: onFavorite,
                            size: 30,
                          ),
                        ],
                      ),
                      _PriceText(dorm.price),
                      const SizedBox(height: 4),
                      _RatingWalkRow(dorm),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          StatusPill(status: dorm.status),
                          const Spacer(),
                          _AmenityIcons(dorm.amenities, max: 2),
                        ],
                      ),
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