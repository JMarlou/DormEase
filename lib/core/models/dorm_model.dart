enum DormStatus { available, almostFull, fullyOccupied }

class DormRoom {
  const DormRoom({
    required this.id,
    required this.roomName,
    required this.roomType,
    required this.monthlyPrice,
    required this.capacity,
    required this.availableSlots,
    this.description = '',
    this.amenities = const [],
  });

  final String id;
  final String roomName;
  final String roomType;
  final int monthlyPrice;
  final int capacity;
  final int availableSlots;
  final String description;
  final List<String> amenities;

  bool get isAvailable => availableSlots > 0;

  /// False when the price is missing or 0 (never show "₱0").
  bool get hasPrice => monthlyPrice > 0;

  factory DormRoom.fromMap(Map<String, dynamic> map) {
    return DormRoom(
      id: map['id']?.toString() ?? '',
      roomName: map['room_name']?.toString() ?? '',
      roomType: map['room_type']?.toString() ?? '',
      monthlyPrice: (map['monthly_price'] as num?)?.round() ?? 0,
      capacity: (map['capacity'] as num?)?.toInt() ?? 0,
      availableSlots: (map['available_slots'] as num?)?.toInt() ?? 0,
      description: map['description']?.toString() ?? '',
      amenities: map['amenities'] is List
          ? List<String>.from(map['amenities'])
          : const [],
    );
  }
}

class Dorm {
  const Dorm({
    required this.id,
    required this.name,
    required this.category,
    required this.roomType,
    required this.price,
    required this.rating,
    required this.reviewCount,
    required this.distanceM,
    required this.status,
    this.roomsLeft = 0,
    this.amenities = const [],
    this.imageAsset,
    this.ownerName = 'Ms. Lorna Reyes',
    this.ownerPhone = '0917 123 4567',
    this.rooms = const [],
    this.imageUrl,
    this.imageUrls = const [],
    this.description = '',
    this.address = '',
    this.latitude,
    this.longitude,
    this.contactNumber = '',
  });

  final List<DormRoom> rooms;

  /// Primary image URL, retained for compatibility with existing widgets.
  final String? imageUrl;

  /// All dorm photos, ordered by `display_order`.
  final List<String> imageUrls;

  final String description;
  final String address;
  final double? latitude;
  final double? longitude;
  final String contactNumber;

  final String id;
  final String name;
  final String category;
  final String roomType;
  final int price;
  final double rating;
  final int reviewCount;
  final int distanceM;
  final DormStatus status;
  final int roomsLeft;
  final List<String> amenities;
  final String? imageAsset;
  final String ownerName;
  final String ownerPhone;

  int get walkMinutes => (distanceM / 80).ceil();

  int get totalAvailableSlots {
    return rooms.fold(0, (total, room) => total + room.availableSlots);
  }

  bool get isAvailable => totalAvailableSlots > 0;

  /// False when no room has a usable price (never show "₱0").
  bool get hasPrice => price > 0;
}

/// Temporary local sample data used when Supabase is not configured.
const List<Dorm> sampleDorms = [
  Dorm(
    id: 'd1',
    name: 'Mabini House',
    category: 'Boarding House',
    roomType: 'Shared',
    price: 3500,
    rating: 4.6,
    reviewCount: 23,
    distanceM: 450,
    status: DormStatus.available,
    amenities: ['wifi', 'ac', 'bath'],
    imageAsset: 'assets/images/mabini_house.jpg',
    ownerName: 'Ms. Lorna Reyes',
    ownerPhone: '0917 123 4567',
  ),
  Dorm(
    id: 'd2',
    name: 'Sampaguita Dorm',
    category: 'Dormitory',
    roomType: 'Bedspace',
    price: 3000,
    rating: 4.5,
    reviewCount: 18,
    distanceM: 600,
    status: DormStatus.almostFull,
    roomsLeft: 2,
    amenities: ['wifi', 'laundry', 'security'],
    imageAsset: 'assets/images/sampaguita_dorm.jpg',
    ownerName: 'Mr. Santos',
    ownerPhone: '0918 222 3344',
  ),
  Dorm(
    id: 'd3',
    name: 'Rizal Boarding House',
    category: 'Boarding House',
    roomType: 'Single',
    price: 4000,
    rating: 4.4,
    reviewCount: 12,
    distanceM: 730,
    status: DormStatus.available,
    amenities: ['wifi', 'ac', 'bath', 'kitchen'],
    imageAsset: 'assets/images/rizal_boarding_house.jpg',
    ownerName: 'Mr. Ramon Cruz',
    ownerPhone: '0919 333 4455',
  ),
  Dorm(
    id: 'd4',
    name: 'GCH Dormitory',
    category: 'Dormitory',
    roomType: 'Shared',
    price: 3000,
    rating: 4.7,
    reviewCount: 120,
    distanceM: 300,
    status: DormStatus.available,
    amenities: ['wifi', 'laundry', 'security'],
    imageAsset: 'assets/images/gch_dormitory.jpg',
    ownerName: 'Mr. Dela Cruz',
    ownerPhone: '0920 444 5566',
  ),
  Dorm(
    id: 'd5',
    name: 'Maple Residence',
    category: 'Dormitory',
    roomType: 'Single',
    price: 3800,
    rating: 4.6,
    reviewCount: 56,
    distanceM: 520,
    status: DormStatus.almostFull,
    roomsLeft: 1,
    amenities: ['wifi', 'ac', 'bath'],
    imageAsset: 'assets/images/maple_residence.jpg',
    ownerName: 'Ms. Tan',
    ownerPhone: '0921 555 6677',
  ),
  Dorm(
    id: 'd6',
    name: 'Dela Cruz Bedspace',
    category: 'Boarding House',
    roomType: 'Bedspace',
    price: 1800,
    rating: 4.2,
    reviewCount: 9,
    distanceM: 880,
    status: DormStatus.available,
    amenities: ['wifi', 'kitchen'],
    imageAsset: 'assets/images/dela_cruz_bedspace.jpg',
    ownerName: 'Aling Rosa',
    ownerPhone: '0922 666 7788',
  ),
];
