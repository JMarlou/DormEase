import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/features/landlord/add_listing_screen.dart';
import 'package:dormease/features/widgets/confirm_dialog.dart';
import 'package:dormease/services/owner_dorm_service.dart';

class EditListingScreen extends StatelessWidget {
  const EditListingScreen({super.key, required this.dorm});

  /// A flattened dorm map from OwnerDormService.fetchMine().
  final Map<String, dynamic> dorm;

  Future<void> _delete(BuildContext context) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete this listing?',
      message: '${dorm['name']} will be removed from Home. '
          'Existing visits and inquiries are kept.',
      confirmLabel: 'Delete',
    );
    if (!ok) return;
    try {
      await OwnerDormService().delete(dorm['id'] as String);
      if (context.mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not delete: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Edit Listing', style: AppText.sectionTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.green900,
        actions: [
          IconButton(
            tooltip: 'Delete listing',
            icon: const Icon(Icons.delete_outline,
                color: AppColors.fullyOccupied),
            onPressed: () => _delete(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ListingForm(
          initial: dorm,
          submitLabel: 'Save changes',
          onSubmit: (d) async {
            await OwnerDormService().update(
              dorm['id'] as String,
              name: d.name,
              address: d.address,
              contactNumber: d.contactNumber,
              description: d.description,
              roomType: d.roomType,
              price: d.price,
              availableSlots: d.availableSlots,
              amenities: d.amenities,
              addPhotos: d.newPhotos,
              removePhotoUrls: d.removedUrls,
            );
            if (context.mounted) Navigator.of(context).pop(true);
          },
        ),
      ),
    );
  }
}