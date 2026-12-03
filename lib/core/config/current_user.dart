import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'package:dormease/core/config/supabase_config.dart';

/// The only place that answers "who is the user?".
class CurrentUser {
  CurrentUser._();

  static String? get id => SupabaseConfig.isConfigured
      ? Supabase.instance.client.auth.currentUser?.id
      : null;

  static bool get isLoggedIn => id != null;
}