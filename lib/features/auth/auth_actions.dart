import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'package:dormease/features/auth/login_screen.dart';

/// Signs the current user out and returns to the Login screen, clearing the
/// navigation stack so the back button can't return to the previous role's UI.
Future<void> signOutAndGoToLogin(BuildContext context) async {
  final navigator = Navigator.of(context);
  try {
    await Supabase.instance.client.auth.signOut();
  } catch (_) {
    // Even if the network call fails, leave the signed-in UI.
  }
  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (_) => false,
  );
}
