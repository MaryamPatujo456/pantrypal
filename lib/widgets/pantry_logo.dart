import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';

/// The PantryPal logo: a pantry jar with leaves and a heart, drawn in code.
class PantryLogo extends StatelessWidget {
  const PantryLogo({super.key, this.size = 96, this.showName = false});

  final double size;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.rose.withValues(alpha: 0.25),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: CustomPaint(painter: _JarPainter()),
    );

    if (!showName) return badge;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        SizedBox(height: size * 0.18),
        Text(
          AppStrings.appName,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: size * 0.32,
                color: AppColors.roseDeep,
              ),
        ),
      ],
    );
  }
}

class _JarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()..isAntiAlias = true;

    paint.color = AppColors.sageDeep;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.50, s * 0.25)
        ..quadraticBezierTo(s * 0.66, s * 0.24, s * 0.66, s * 0.10)
        ..quadraticBezierTo(s * 0.52, s * 0.11, s * 0.50, s * 0.25)
        ..close(),
      paint,
    );

    paint.color = AppColors.sage;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.50, s * 0.25)
        ..quadraticBezierTo(s * 0.38, s * 0.24, s * 0.37, s * 0.14)
        ..quadraticBezierTo(s * 0.48, s * 0.14, s * 0.50, s * 0.25)
        ..close(),
      paint,
    );

    canvas.drawRRect(
      RRect.fromLTRBR(s * 0.30, s * 0.25, s * 0.70, s * 0.36, Radius.circular(s * 0.04)),
      paint,
    );

    paint.color = AppColors.white;
    canvas.drawRRect(
      RRect.fromLTRBR(s * 0.24, s * 0.35, s * 0.76, s * 0.84, Radius.circular(s * 0.13)),
      paint,
    );

    paint.color = AppColors.roseLight;
    canvas.drawRRect(
      RRect.fromLTRBR(s * 0.32, s * 0.51, s * 0.68, s * 0.71, Radius.circular(s * 0.05)),
      paint,
    );

    paint.color = AppColors.roseDeep;
    final cx = s * 0.5;
    final cy = s * 0.61;
    final w = s * 0.065;
    canvas.drawPath(
      Path()
        ..moveTo(cx, cy + w * 0.75)
        ..cubicTo(cx - w * 1.3, cy - w * 0.1, cx - w * 0.55, cy - w * 1.0, cx, cy - w * 0.35)
        ..cubicTo(cx + w * 0.55, cy - w * 1.0, cx + w * 1.3, cy - w * 0.1, cx, cy + w * 0.75)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
