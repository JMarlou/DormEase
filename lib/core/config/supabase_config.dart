class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');

  static const String _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static const String _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String cartoApiKey = String.fromEnvironment('CARTO_API_KEY');

  static String get anonKey =>
      _publishableKey.isNotEmpty ? _publishableKey : _anonKey;

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
