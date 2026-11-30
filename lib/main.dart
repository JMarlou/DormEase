import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dormease/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final supabaseUrl =
      const String.fromEnvironment('SUPABASE_URL');

  final supabaseKey =
      const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  print('SUPABASE URL PRESENT: ${supabaseUrl.isNotEmpty}');
  print('SUPABASE KEY PRESENT: ${supabaseKey.isNotEmpty}');

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseKey,
  );

  try {
    final response = await Supabase.instance.client
        .from('dormitories')
        .select('id')
        .limit(1);

    print('SUPABASE CONNECTION SUCCESSFUL!');
    print('Database response: $response');
  } catch (error) {
    print('SUPABASE CONNECTION FAILED!');
    print(error);
  }

  runApp(const DormEaseApp());
}
