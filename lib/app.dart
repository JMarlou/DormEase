import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/theme/app_theme.dart';
import 'package:dormease/features/home/home_screen.dart';

class DormEaseApp extends StatelessWidget {
  const DormEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DormEase',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomeScreen(),
    );
  }
}