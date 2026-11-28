import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';

/// Text styles. Poppins = headings, Inter = body.
/// Until the font files are added to assets/fonts and registered in
/// pubspec.yaml, Flutter simply falls back to the default font.
class AppText {
  AppText._();

  static const String heading = 'Poppins';
  static const String body = 'Inter';

  static const display = TextStyle(
    fontFamily: heading,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: AppColors.green900,
  );

  static const sectionTitle = TextStyle(
    fontFamily: heading,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.green900,
  );

  static const cardTitle = TextStyle(
    fontFamily: heading,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.green900,
  );

  static const price = TextStyle(
    fontFamily: heading,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.green900,
  );

  static const bodyText = TextStyle(
    fontFamily: body,
    fontSize: 14,
    color: AppColors.textSecondary,
  );

  static const button = TextStyle(
    fontFamily: body,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  static const label = TextStyle(
    fontFamily: body,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.green900,
  );

  static const caption = TextStyle(
    fontFamily: body,
    fontSize: 12,
    color: AppColors.textSecondary,
  );
}