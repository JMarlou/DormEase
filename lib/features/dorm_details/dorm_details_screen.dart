import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/utils/helpers.dart';

class DormDetailsScreen extends StatelessWidget {
  const DormDetailsScreen({
    super.key,
    required this.dorm,
    this.onViewOnMap,
  });

  final Dorm dorm;
  final VoidCallback? onViewOnMap;

  List<String> get _galleryUrls {
    final urls = dorm.imageUrls
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList();

    final primary = dorm.imageUrl?.trim() ?? '';
    if (primary.isNotEmpty && !urls.contains(primary)) {
      urls.insert(0, primary);
    }
    return urls;
  }

  void _copyContact(BuildContext context) {
    final phone = dorm.ownerPhone.trim().isNotEmpty
        ? dorm.ownerPhone.trim()
        : dorm.contactNumber.trim();

    if (phone.isEmpty) return;

    Clipboard.setData(ClipboardData(text: phone));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Contact number copied')));
  }

  @override
  Widget build(BuildContext context) {
    final phone = dorm.ownerPhone.trim().isNotEmpty
        ? dorm.ownerPhone.trim()
        : dorm.contactNumber.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTitle(),
                    const SizedBox(height: 18),
                    _buildRating(),
                    const SizedBox(height: 20),
                    _buildPrice(),
                    const SizedBox(height: 24),
                    _buildDescription(),
                    const SizedBox(height: 24),
                    _buildRooms(),
                    const SizedBox(height: 24),
                    _buildAmenities(),
                    const SizedBox(height: 24),
                    _buildLocation(),
                    if (onViewOnMap != null) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onViewOnMap,
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: const Text('View on Maps'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.green900,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _buildLandlord(phone),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: phone.isEmpty
                            ? null
                            : () => _copyContact(context),
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copy landlord contact'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.green900,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final urls = _galleryUrls;
    final hasAsset = (dorm.imageAsset ?? '').trim().isNotEmpty;

    return SizedBox(
      height: 270,
      child: Stack(
        children: [
          Positioned.fill(
            child: urls.isNotEmpty
                ? _DormPhotoGallery(imageUrls: urls, title: dorm.name)
                : hasAsset
                ? GestureDetector(
                    onTap: () => _openAssetPhoto(context),
                    child: Image.asset(
                      dorm.imageAsset!,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imageFallback(),
                    ),
                  )
                : _imageFallback(),
          ),
          Positioned(
            top: 14,
            left: 16,
            child: _circleButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }

  void _openAssetPhoto(BuildContext context) {
    final asset = dorm.imageAsset;
    if (asset == null || asset.trim().isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _FullScreenDormGallery(
          imageUrls: const [],
          assetPath: asset,
          initialIndex: 0,
          title: dorm.name,
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: AppColors.green100,
      child: const Center(
        child: Icon(
          Icons.home_work_rounded,
          size: 64,
          color: AppColors.green700,
        ),
      ),
    );
  }

  Widget _circleButton({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: AppColors.green900),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(dorm.name, style: AppText.display),
        const SizedBox(height: 7),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 17,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                dorm.address.isNotEmpty
                    ? dorm.address
                    : 'Location not provided',
                style: AppText.bodyText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.green100,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            dorm.category,
            style: AppText.label.copyWith(color: AppColors.green900),
          ),
        ),
      ],
    );
  }

  Widget _buildRating() {
    return Row(
      children: [
        const Icon(Icons.star_rounded, color: Colors.amber, size: 21),
        const SizedBox(width: 5),
        Text(
          dorm.rating > 0 ? dorm.rating.toStringAsFixed(1) : 'No ratings yet',
          style: AppText.cardTitle,
        ),
        if (dorm.reviewCount > 0) ...[
          const SizedBox(width: 5),
          Text('(${dorm.reviewCount} reviews)', style: AppText.bodyText),
        ],
        const Spacer(),
        const Icon(
          Icons.directions_walk_rounded,
          size: 17,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 4),
        Text(
          dorm.distanceM > 0
              ? '${dorm.walkMinutes} min walk'
              : 'Distance unavailable',
          style: AppText.bodyText,
        ),
      ],
    );
  }

  Widget _buildPrice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.green900,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Starting monthly price',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 5),
          Text(
            '${formatPeso(dorm.price)} / month',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription() {
    return _section(
      title: 'About this place',
      child: Text(
        dorm.description.trim().isNotEmpty
            ? dorm.description
            : 'No description has been provided for this listing.',
        style: AppText.bodyText.copyWith(height: 1.5),
      ),
    );
  }

  Widget _buildRooms() {
    return _section(
      title: 'Available rooms',
      child: dorm.rooms.isEmpty
          ? const Text(
              'No room information is available yet.',
              style: AppText.bodyText,
            )
          : Column(
              children: dorm.rooms.map((room) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              room.roomName,
                              style: AppText.cardTitle,
                            ),
                          ),
                          Text(
                            room.isAvailable ? 'Available' : 'Full',
                            style: TextStyle(
                              color: room.isAvailable
                                  ? AppColors.available
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(room.roomType, style: AppText.bodyText),
                      const SizedBox(height: 10),
                      Text(
                        '${formatPeso(room.monthlyPrice)} / month',
                        style: AppText.cardTitle.copyWith(
                          color: AppColors.green900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${room.availableSlots} of ${room.capacity} slots available',
                        style: AppText.bodyText,
                      ),
                      if (room.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          room.description,
                          style: AppText.bodyText.copyWith(height: 1.4),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildAmenities() {
    const labels = {
      'wifi': 'Wi-Fi',
      'ac': 'Air conditioning',
      'bath': 'Private bathroom',
      'laundry': 'Laundry',
      'security': 'Security',
      'kitchen': 'Kitchen',
    };

    return _section(
      title: 'Amenities',
      child: dorm.amenities.isEmpty
          ? const Text('No amenities listed.', style: AppText.bodyText)
          : Wrap(
              spacing: 9,
              runSpacing: 9,
              children: dorm.amenities.map((amenity) {
                final label = labels[amenity.toLowerCase()] ?? amenity;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: AppColors.green700,
                        size: 17,
                      ),
                      const SizedBox(width: 6),
                      Text(label, style: AppText.label),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildLocation() {
    return _section(
      title: 'Location',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.location_on_rounded, color: AppColors.green900),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                dorm.address.isNotEmpty ? dorm.address : 'No address provided.',
                style: AppText.bodyText.copyWith(height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLandlord(String phone) {
    return _section(
      title: 'Landlord information',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 25,
              backgroundColor: AppColors.green100,
              child: Icon(Icons.person_rounded, color: AppColors.green900),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dorm.ownerName, style: AppText.cardTitle),
                  const SizedBox(height: 4),
                  Text(
                    phone.isNotEmpty
                        ? phone
                        : 'Contact information unavailable',
                    style: AppText.bodyText,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({required String title, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.sectionTitle),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

class _DormPhotoGallery extends StatefulWidget {
  const _DormPhotoGallery({required this.imageUrls, required this.title});

  final List<String> imageUrls;
  final String title;

  @override
  State<_DormPhotoGallery> createState() => _DormPhotoGalleryState();
}

class _DormPhotoGalleryState extends State<_DormPhotoGallery> {
  late final PageController _controller;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openGallery(int index) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _FullScreenDormGallery(
          imageUrls: widget.imageUrls,
          title: widget.title,
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.imageUrls.length,
          onPageChanged: (index) => setState(() => _currentPage = index),
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () => _openGallery(index),
              child: Image.network(
                widget.imageUrls[index],
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.green100,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    size: 50,
                    color: AppColors.green700,
                  ),
                ),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: AppColors.green100,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.green900,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        Positioned(
          bottom: 14,
          left: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.zoom_in_rounded, color: Colors.white, size: 16),
                SizedBox(width: 5),
                Text(
                  'Tap to enlarge',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
        if (widget.imageUrls.length > 1)
          Positioned(
            bottom: 14,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_currentPage + 1} / ${widget.imageUrls.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FullScreenDormGallery extends StatefulWidget {
  const _FullScreenDormGallery({
    required this.imageUrls,
    required this.title,
    this.initialIndex = 0,
    this.assetPath,
  });

  final List<String> imageUrls;
  final String title;
  final int initialIndex;
  final String? assetPath;

  @override
  State<_FullScreenDormGallery> createState() => _FullScreenDormGalleryState();
}

class _FullScreenDormGalleryState extends State<_FullScreenDormGallery> {
  late final PageController _controller;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildImage(int index) {
    if (widget.assetPath != null) {
      return Image.asset(
        widget.assetPath!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Icon(
          Icons.broken_image_outlined,
          color: Colors.white,
          size: 64,
        ),
      );
    }

    return Image.network(
      widget.imageUrls[index],
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Icon(
        Icons.broken_image_outlined,
        color: Colors.white,
        size: 64,
      ),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.assetPath != null ? 1 : widget.imageUrls.length;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: count,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              return Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: _buildImage(index),
                ),
              );
            },
          ),
          if (count > 1)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_currentPage + 1} / $count',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
