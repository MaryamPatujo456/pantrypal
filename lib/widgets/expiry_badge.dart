import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../logic/expiry_helper.dart';

/// Coloured pill: green = fresh, amber = expiring soon, red = expired.
class ExpiryBadge extends StatelessWidget {
  const ExpiryBadge({super.key, required this.daysLeft, required this.status, this.long = false});

  final int daysLeft;
  final ExpiryStatus status;
  final bool long;

  static Color colorFor(ExpiryStatus s) => switch (s) {
        ExpiryStatus.fresh => AppColors.fresh,
        ExpiryStatus.expiringSoon => AppColors.expiringSoon,
        ExpiryStatus.expired => AppColors.expired,
      };

  static Color lightColorFor(ExpiryStatus s) => switch (s) {
        ExpiryStatus.fresh => AppColors.freshLight,
        ExpiryStatus.expiringSoon => AppColors.expiringSoonLight,
        ExpiryStatus.expired => AppColors.expiredLight,
      };

  static IconData iconFor(ExpiryStatus s) => switch (s) {
        ExpiryStatus.fresh => Icons.eco_rounded,
        ExpiryStatus.expiringSoon => Icons.schedule_rounded,
        ExpiryStatus.expired => Icons.warning_amber_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: lightColorFor(status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconFor(status), size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            long ? ExpiryHelper.label(daysLeft) : ExpiryHelper.shortLabel(daysLeft),
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
