import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/features/widgets/custom_button.dart';
import 'package:dormease/services/owner_dorm_service.dart';

class ListingFormData {
  ListingFormData({
    required this.name,
    required this.address,
    required this.contactNumber,
    required this.roomType,
    required this.price,
    required this.availableSlots,
    required this.amenities,
    required this.description,
    required this.newPhotos,
    required this.removedUrls,
  });

  final String name, address, contactNumber, roomType, description;
  final int price, availableSlots;
  final List<String> amenities;
  final List<DormPhoto> newPhotos;
  final List<String> removedUrls;
}

const _amenityKeys = {
  'wifi': 'Wi-Fi',
  'ac': 'Aircon',
  'bath': 'Own bath',
  'laundry': 'Laundry',
  'security': 'Security',
  'kitchen': 'Kitchen',
};

class ListingForm extends StatefulWidget {
  const ListingForm({
    super.key,
    this.initial,
    required this.submitLabel,
    required this.onSubmit,
  });

  /// A flattened dorm map from OwnerDormService when editing.
  final Map<String, dynamic>? initial;
  final String submitLabel;
  final Future<void> Function(ListingFormData data) onSubmit;

  @override
  State<ListingForm> createState() => _ListingFormState();
}

class _ListingFormState extends State<ListingForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name, _address, _contact, _price, _slots,
      _desc;
  late String _roomType;
  late final Set<String> _amenities;
  late final List<String> _existingUrls;
  final List<String> _removedUrls = [];
  final List<DormPhoto> _newPhotos = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.initial ?? const {};
    _name = TextEditingController(text: d['name'] as String? ?? '');
    _address = TextEditingController(text: d['address'] as String? ?? '');
    _contact =
        TextEditingController(text: d['contact_number'] as String? ?? '');
    _price =
        TextEditingController(text: d['price'] == null ? '' : '${d['price']}');
    _slots = TextEditingController(text: '${d['available_slots'] ?? 1}');
    _desc = TextEditingController(text: d['description'] as String? ?? '');
    _roomType = d['room_type'] as String? ?? 'Single';
    _amenities = Set<String>.from(d['amenities'] ?? const <String>[]);
    _existingUrls = List<String>.from(d['image_urls'] ?? const <String>[]);
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _contact, _price, _slots, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final files =
        await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 1600);
    final photos = <DormPhoto>[];
    for (final f in files) {
      photos.add(DormPhoto(f.name, await f.readAsBytes()));
    }
    if (mounted) setState(() => _newPhotos.addAll(photos));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.onSubmit(ListingFormData(
        name: _name.text.trim(),
        address: _address.text.trim(),
        contactNumber: _contact.text.trim(),
        roomType: _roomType,
        price: int.parse(_price.text.trim()),
        availableSlots: int.parse(_slots.text.trim()),
        amenities: _amenities.toList(),
        description: _desc.text.trim(),
        newPhotos: _newPhotos,
        removedUrls: _removedUrls,
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not save: $e')));
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.green100),
        ),
      );

  Widget _thumb(Widget image, VoidCallback onRemove) => Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 88, height: 88, child: image),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton.filled(
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 16),
              tooltip: 'Remove photo',
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          TextFormField(
            controller: _name,
            decoration: _dec('Dorm name'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a name' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            decoration: _dec('Address'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter the address' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _contact,
            keyboardType: TextInputType.phone,
            decoration: _dec('Contact number (optional)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _roomType,
            decoration: _dec('Room type'),
            items: const [
              DropdownMenuItem(value: 'Single', child: Text('Single')),
              DropdownMenuItem(value: 'Shared', child: Text('Shared')),
              DropdownMenuItem(value: 'Bedspace', child: Text('Bedspace')),
            ],
            onChanged: (v) => setState(() => _roomType = v ?? _roomType),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _price,
            keyboardType: TextInputType.number,
            decoration: _dec('Price per month (₱)'),
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              return (n == null || n < 0) ? 'Enter a price' : null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _slots,
            keyboardType: TextInputType.number,
            decoration: _dec('Available slots (0 = fully occupied)'),
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              return (n == null || n < 0) ? 'Enter a number' : null;
            },
          ),
          const SizedBox(height: 16),
          const Text('Amenities', style: AppText.label),
          Wrap(
            spacing: 8,
            children: [
              for (final e in _amenityKeys.entries)
                FilterChip(
                  label: Text(e.value),
                  selected: _amenities.contains(e.key),
                  selectedColor: AppColors.green100,
                  onSelected: (on) => setState(() =>
                      on ? _amenities.add(e.key) : _amenities.remove(e.key)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            maxLines: 3,
            decoration: _dec('Description (optional)'),
          ),
          const SizedBox(height: 16),
          const Text('Photos', style: AppText.label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final url in _existingUrls)
                _thumb(Image.network(url, fit: BoxFit.cover), () {
                  setState(() {
                    _existingUrls.remove(url);
                    _removedUrls.add(url);
                  });
                }),
              for (final p in _newPhotos)
                _thumb(Image.memory(p.bytes, fit: BoxFit.cover),
                    () => setState(() => _newPhotos.remove(p))),
              OutlinedButton.icon(
                onPressed: _pickPhotos,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Add photos'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          CustomButton(
            label: _saving ? 'Saving…' : widget.submitLabel,
            onPressed: _saving ? null : _submit,
          ),
        ],
      ),
    );
  }
}

class AddListingScreen extends StatelessWidget {
  const AddListingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Add Listing', style: AppText.sectionTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.green900,
      ),
      body: SafeArea(
        child: ListingForm(
          submitLabel: 'Save listing',
          onSubmit: (d) async {
            await OwnerDormService().add(
              name: d.name,
              address: d.address,
              contactNumber: d.contactNumber,
              description: d.description,
              roomType: d.roomType,
              price: d.price,
              availableSlots: d.availableSlots,
              amenities: d.amenities,
              photos: d.newPhotos,
            );
            if (context.mounted) Navigator.of(context).pop(true);
          },
        ),
      ),
    );
  }
}