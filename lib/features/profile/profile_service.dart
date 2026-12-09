import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dormease/core/config/current_user.dart';
import 'package:dormease/features/profile/profile_model.dart';

class ProfileService {
  ProfileService._();

  static final ProfileService instance = ProfileService._();

  final SupabaseClient _client = Supabase.instance.client;

  /// Retrieves the currently authenticated user's profile.
  Future<ProfileModel?> getCurrentProfile() async {
    final userId = CurrentUser.id;

    if (userId == null) {
      throw Exception('No authenticated user found.');
    }

    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Unable to retrieve authenticated user.');
    }

    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return ProfileModel.fromMap(response, email: user.email ?? '');
  }

  /// Updates the currently authenticated user's profile.
  Future<void> updateProfile({
    required String fullName,
    String? phone,
    String? avatarUrl,
  }) async {
    final userId = CurrentUser.id;

    if (userId == null) {
      throw Exception('No authenticated user found.');
    }

    await _client
        .from('profiles')
        .update({
          'full_name': fullName.trim(),
          'phone': phone?.trim(),
          'avatar_url': avatarUrl,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', userId);
  }
}
