
import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/widgets/status_pill.dart';

// Shared card shadow
const List<BoxShadow> softShadow = [
  BoxShadow(
    color: Color(0x0D31462F),
    blurRadius: 20,
    offset: Offset(0, 6),
  ),
];

// Amenity icons
IconData amenityIcon(String key) => switch (key) {
      'wifi' => Icons.wifi_rounded,
      'ac' => Icons.ac_unit_rounded,
      'bath' => Icons.shower_outlined,
      'laundry' => Icons.local_laundry_service_outlined,
      'security' => Icons.shield_outlined,
      'kitchen' => Icons.kitchen_outlined,
      _ => Icons.check_circle_outline_rounded,
    };

/// Dorm photo. Supports Supabase URLs and local assets.
class DormImage extends StatelessWidget {
  const DormImage({
    super.key,
    this.asset,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(12),
    ),
  });

  final String? asset;
  final String? imageUrl;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget image;

    if (imageUrl != null && imageUrl!.isNotEmpty) {
      image = Image.network(
        imageUrl!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const _ImagePlaceholder();
        },
      );
    } else if (asset != null && asset!.isNotEmpty) {
      image = Image.asset(
        asset!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const _ImagePlaceholder();
        },
      );
    } else {
      image = const _ImagePlaceholder();
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: image,
      ),
    );
  }
}

// Image placeholder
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
            colors: [
              AppColors.green100,
              AppColors.green300,
            ],
          ),
        ),
        child: Center(
          child: Icon(
            Icons.apartment_rounded,
            size: 36,
            color: AppColors.green700,
          ),
        ),
      ),
    );
  }
}

// Favorite button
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
          boxShadow: const [
            BoxShadow(
              color: Color(0x18000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          isFavorite
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          size: size * 0.55,
          color: isFavorite ? AppColors.heart : AppColors.green900,
        ),
      ),
    );
  }
}

// Room prices
class _RoomPrices extends StatelessWidget {
  const _RoomPrices(this.dorm);

  final Dorm dorm;

  @override
  Widget build(BuildContext context) {
    if (dorm.rooms.isEmpty) {
      return const Text(
        'Price unavailable',
        style: AppText.caption,
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 3,
      children: dorm.rooms.map((room) {
        return Text(
          '${room.roomType}: ${room.hasPrice ? formatPeso(room.monthlyPrice) : kPriceUnavailable}',
          style: AppText.caption.copyWith(
            color: AppColors.green900,
            fontWeight: FontWeight.w600,
          ),
        );
      }).toList(),
    );
  }
}

// Rating and walking distance
class _RatingWalkRow extends StatelessWidget {
  const _RatingWalkRow(this.dorm);

  final Dorm dorm;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.star_rounded,
          size: 16,
          color: AppColors.star,
        ),
        const SizedBox(width: 3),
        Text(
          dorm.reviewCount > 0
              ? '${dorm.rating.toStringAsFixed(1)} (${dorm.reviewCount})'
              : 'New listing',
          style: AppText.caption,
        ),
        if (dorm.distanceM > 0) ...[
          const SizedBox(width: 6),
          const Text('·', style: AppText.caption),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${dorm.walkMinutes} min walk',
              style: AppText.caption,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}

// Amenity icons
class _AmenityIcons extends StatelessWidget {
  const _AmenityIcons(
    this.amenities, {
    this.max = 3,
  });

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
            child: Icon(
              amenityIcon(a),
              size: 16,
              color: AppColors.green700,
            ),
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
    final availableSlots = dorm.totalAvailableSlots;
    final showRoomsLeft = availableSlots > 0;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.border,
          width: 0.7,
        ),
        boxShadow: softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  DormImage(
                    asset: dorm.imageAsset,
                    imageUrl: dorm.imageUrl,
                    height: 130,
                    width: double.infinity,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: FavoriteButton(
                      isFavorite: isFavorite,
                      onTap: onFavorite,
                    ),
                  ),
                  if (showRoomsLeft)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.green900,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$availableSlots slot${availableSlots == 1 ? '' : 's'} available',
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
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dorm.name,
                      style: AppText.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    _RoomPrices(dorm),
                    const SizedBox(height: 5),
                    _RatingWalkRow(dorm),
                    const SizedBox(height: 8),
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.border,
          width: 0.7,
        ),
        boxShadow: softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DormImage(
                  asset: dorm.imageAsset,
                  imageUrl: dorm.imageUrl,
                  width: 96,
                  height: 104,
                  borderRadius: BorderRadius.circular(14),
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
                              dorm.name,
                              style: AppText.cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          FavoriteButton(
                            isFavorite: isFavorite,
                            onTap: onFavorite,
                            size: 30,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      _RoomPrices(dorm),
                      const SizedBox(height: 5),
                      _RatingWalkRow(dorm),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          StatusPill(status: dorm.status),
                          const Spacer(),
                          _AmenityIcons(
                            dorm.amenities,
                            max: 2,
                          ),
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
