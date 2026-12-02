import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../widgets/pantry_logo.dart';

/// Logo + title + subtitle used at the top of the auth screens.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle, this.logoSize = 80});

  final String title;
  final String subtitle;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        PantryLogo(size: logoSize),
        const SizedBox(height: AppSizes.lg),
        Text(title, style: textTheme.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: AppSizes.sm),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
