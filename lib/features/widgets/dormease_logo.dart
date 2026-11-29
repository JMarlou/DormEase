import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';

/// DormEase logo. Falls back to a simple pin + text if the image is missing.
class DormEaseLogo extends StatelessWidget {
  const DormEaseLogo({super.key, this.height = 32, this.pinOnly = false});

  final double height;
  final bool pinOnly;

  @override
  Widget build(BuildContext context) {
    final asset = pinOnly
        ? 'assets/images/dormease_pin.png'
        : 'assets/images/dormease_logo.png';

    return Image.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'DormEase',
      errorBuilder: (context, error, stackTrace) =>
          _Fallback(height: height, pinOnly: pinOnly),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.height, required this.pinOnly});

  final double height;
  final bool pinOnly;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.location_on_rounded, size: height, color: AppColors.green900),
        if (!pinOnly)
          Text(
            'DormEase',
            style: AppText.cardTitle.copyWith(fontSize: height * 0.7),
          ),
      ],
    );
  }
}