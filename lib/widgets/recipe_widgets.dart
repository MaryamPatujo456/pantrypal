import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../models/recipe.dart';
import '../models/recipe_match.dart';

/// Recipe illustration: a soft gradient with a food emoji. If the recipe
/// has an online image (e.g. from a future API) that is shown instead.
class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    required this.recipe,
    this.height = 140,
    this.radius = AppSizes.radiusLg,
    this.emojiSize,
  });

  final Recipe recipe;
  final double height;
  final double radius;
  final double? emojiSize;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.recipeGradients[recipe.category] ??
        const [AppColors.roseLight, AppColors.beige];
    final illustration = Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -height * 0.15,
            top: -height * 0.15,
            child: Container(
              width: height * 0.6,
              height: height * 0.6,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -height * 0.1,
            bottom: -height * 0.2,
            child: Container(
              width: height * 0.5,
              height: height * 0.5,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Center(
            child: Text(recipe.emoji, style: TextStyle(fontSize: emojiSize ?? height * 0.42)),
          ),
        ],
      ),
    );

    final url = recipe.imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null
          ? illustration
          : Image.network(
              url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => illustration,
            ),
    );
  }
}

/// Small coloured pill describing how well a recipe matches the pantry.
class MatchChip extends StatelessWidget {
  const MatchChip({super.key, required this.match});

  final RecipeMatch match;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, String text) = switch (match.level) {
      MatchLevel.ready => (AppColors.freshLight, AppColors.fresh, 'Ready to cook'),
      MatchLevel.almost => (
          AppColors.expiringSoonLight,
          AppColors.expiringSoon,
          'Missing ${match.missing.length}'
        ),
      MatchLevel.needShopping => (
          AppColors.roseLight,
          AppColors.roseDeep,
          'Missing ${match.missing.length}'
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

/// Tiny icon + text pair, e.g. "⏱ 25 min".
class InfoPill extends StatelessWidget {
  const InfoPill({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 3),
        Text(text, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }
}

/// Vertical recipe card for horizontal carousels and grids.
class RecipeCard extends StatelessWidget {
  const RecipeCard({super.key, required this.recipe, this.match, this.onTap, this.width});

  final Recipe recipe;
  final RecipeMatch? match;
  final VoidCallback? onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecipeImage(recipe: recipe, height: 110, radius: 0),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        InfoPill(icon: Icons.schedule_rounded, text: '${recipe.totalMinutes} min'),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            recipe.difficulty,
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (match != null) ...[const SizedBox(height: 8), MatchChip(match: match!)],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal recipe row for vertical lists.
class RecipeListTile extends StatelessWidget {
  const RecipeListTile({
    super.key,
    required this.recipe,
    this.match,
    this.onTap,
    this.trailing,
    this.subtitle,
  });

  final Recipe recipe;
  final RecipeMatch? match;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                child: RecipeImage(recipe: recipe, height: 76, radius: AppSizes.radiusMd),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipe.name,
                        style: textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      subtitle ?? '${recipe.category} · ${recipe.cuisine}',
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InfoPill(icon: Icons.schedule_rounded, text: '${recipe.totalMinutes} min'),
                        InfoPill(icon: Icons.signal_cellular_alt_rounded, text: recipe.difficulty),
                        if (match != null) MatchChip(match: match!),
                      ],
                    ),
                  ],
                ),
              ),
              trailing ?? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
