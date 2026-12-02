import 'dart:io';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_constants.dart';
import '../constants/app_sizes.dart';
import '../logic/unit_converter.dart';
import '../models/ingredient.dart';
import 'app_card.dart';
import 'expiry_badge.dart';

/// Ingredient photo, or its category emoji if there is no photo.
class IngredientAvatar extends StatelessWidget {
  const IngredientAvatar({super.key, required this.ingredient, this.size = 56});

  final Ingredient ingredient;
  final double size;

  @override
  Widget build(BuildContext context) {
    final category = AppConstants.categoryByName(ingredient.category);
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      alignment: Alignment.center,
      child: Text(category.emoji, style: TextStyle(fontSize: size * 0.48)),
    );

    final path = ingredient.imagePath;
    if (path == null || path.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.32),
      child: Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

/// Pantry item card used in lists.
class IngredientCard extends StatelessWidget {
  const IngredientCard({
    super.key,
    required this.ingredient,
    required this.warningDays,
    this.onTap,
    this.trailing,
  });

  final Ingredient ingredient;
  final int warningDays;
  final VoidCallback? onTap;
  final Widget? trailing;

  static IconData locationIcon(String location) => switch (location) {
        'Fridge' => Icons.kitchen_rounded,
        'Freezer' => Icons.ac_unit_rounded,
        _ => Icons.inventory_2_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IngredientAvatar(ingredient: ingredient),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ingredient.name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      '${UnitConverter.format(ingredient.quantity)} ${ingredient.unit}',
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Icon(locationIcon(ingredient.storageLocation),
                        size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        ingredient.storageLocation,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ExpiryBadge(
                  daysLeft: ingredient.daysUntilExpiry,
                  status: ingredient.expiryStatus(warningDays),
                ),
              ],
            ),
          ),
          trailing ?? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
