import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'package:dormease/app.dart';
import 'package:dormease/core/config/supabase_config.dart';

const _testEmail = String.fromEnvironment('TEST_EMAIL');
const _testPassword = String.fromEnvironment('TEST_PASSWORD');

/// Table used for the debug connection check. Change it if the group
/// agrees on a different table name.
const _healthCheckTable = 'dormitories';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('SUPABASE CONFIGURED: ${SupabaseConfig.isConfigured}');

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );

    if (kDebugMode) {
      await _checkConnection();
      await _signInTestUser();
    }
  }

  runApp(const DormEaseApp());
}

Future<void> _checkConnection() async {
  try {
    final response = await Supabase.instance.client
        .from(_healthCheckTable)
        .select('id')
        .limit(1);
    debugPrint('SUPABASE CONNECTION SUCCESSFUL! Response: $response');
  } catch (error) {
    debugPrint('SUPABASE CONNECTION FAILED: $error');
  }
}

/// Debug only: sign in the shared test user until real login is merged.
Future<void> _signInTestUser() async {
  final auth = Supabase.instance.client.auth;
  if (auth.currentUser != null || _testEmail.isEmpty) return;
  try {
    await auth.signInWithPassword(email: _testEmail, password: _testPassword);
  } catch (error) {
    debugPrint('Test login failed: $error');
  }
}