class ProfileModel {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String role;
  final String? avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProfileModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    required this.role,
    this.avatarUrl,
    this.createdAt,
    this.updatedAt,
  });

  /// Converts a Supabase profile record into a ProfileModel.
  factory ProfileModel.fromMap(
    Map<String, dynamic> map, {
    required String email,
  }) {
    return ProfileModel(
      id: map['id'] as String,
      fullName: map['full_name'] as String? ?? '',
      email: email,
      phone: map['phone'] as String?,
      role: map['role'] as String? ?? 'student',
      avatarUrl: map['avatar_url'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())
          : null,
    );
  }

  /// Converts editable profile fields into a Supabase update map.
  Map<String, dynamic> toUpdateMap() {
    return {
      'full_name': fullName,
      'phone': phone,
      'avatar_url': avatarUrl,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  bool get isStudent => !isLandlord; // 'student' or 'tenant'

  bool get isLandlord => role == 'landlord';

  String get displayRole {
    switch (role) {
      case 'student':
      case 'tenant':
        return 'Student / Tenant';
      case 'landlord':
        return 'Landlord';
      default:
        return 'User';
    }
  }
}
