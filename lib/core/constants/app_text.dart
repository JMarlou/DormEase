
import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';

/// DormEase typography system.
/// Poppins for headings and emphasis; Inter for body content.
class AppText {
  AppText._();

  static const String heading = 'Poppins';
  static const String body = 'Inter';

  // Main headings
  static const display = TextStyle(
    fontFamily: heading,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.6,
    color: AppColors.green900,
  );

  static const sectionTitle = TextStyle(
    fontFamily: heading,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.3,
    color: AppColors.green900,
  );

  // Cards and listing information
  static const cardTitle = TextStyle(
    fontFamily: heading,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.green900,
  );

  static const price = TextStyle(
    fontFamily: heading,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.green900,
  );

  // General content
  static const bodyText = TextStyle(
    fontFamily: body,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  static const button = TextStyle(
    fontFamily: body,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: AppColors.textOnPrimary,
  );

  // Supporting information
  static const label = TextStyle(
    fontFamily: body,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.green900,
  );

  static const caption = TextStyle(
    fontFamily: body,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  // Additional hierarchy styles
  static const subtitle = TextStyle(
    fontFamily: body,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  static const smallLabel = TextStyle(
    fontFamily: body,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.textMuted,
  );
}
