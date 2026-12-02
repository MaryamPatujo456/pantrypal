import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../models/recipe.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';

/// Suggests suitable alternatives for missing ingredients in one recipe.
class SubstitutionScreen extends StatelessWidget {
  const SubstitutionScreen({super.key, required this.recipeId, this.focusIngredient});

  final String recipeId;
  final String? focusIngredient; // normalized name to show first

  @override
  Widget build(BuildContext context) {
    final recipes = context.watch<RecipeProvider>();
    final inventory = context.watch<InventoryProvider>();
    final settings = context.watch<SettingsProvider>();
    final recipe = recipes.byId(recipeId);

    if (recipe == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox());
    }

    final match = recipes.matchFor(recipe, inventory.active, settings.normalizedStaples);
    final engine = recipes.substitutions;

    // Missing ingredients first, then any other ingredient with known swaps.
    final targets = <RecipeIngredient>[
      ...match.missing,
      ...recipe.ingredients.where(
        (i) => !match.missing.contains(i) && engine.hasRulesFor(i.normalizedName, recipe),
      ),
    ];
    if (focusIngredient != null) {
      targets.sort((a, b) => (b.normalizedName == focusIngredient ? 1 : 0)
          .compareTo(a.normalizedName == focusIngredient ? 1 : 0));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Substitutions')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          Text('For ${recipe.name}', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSizes.sm),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.expiringSoonLight,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, color: AppColors.expiringSoon),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Substitutions may change the taste or texture. Only swaps suitable for this type of dish are shown.',
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          if (targets.isEmpty)
            const EmptyState(
              icon: Icons.swap_horiz_rounded,
              title: 'No substitutions needed',
              message: 'You have everything, or there are no suitable swaps for this recipe.',
            ),
          for (final ing in targets) _SubstitutionCard(recipe: recipe, ingredient: ing, isMissing: match.missing.contains(ing)),
        ],
      ),
    );
  }
}

class _SubstitutionCard extends StatelessWidget {
  const _SubstitutionCard({required this.recipe, required this.ingredient, required this.isMissing});

  final Recipe recipe;
  final RecipeIngredient ingredient;
  final bool isMissing;

  @override
  Widget build(BuildContext context) {
    final engine = context.read<RecipeProvider>().substitutions;
    final pantry = context.read<InventoryProvider>().active;
    final suggestions = engine.suggest(ingredient.normalizedName, recipe, pantry);

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSizes.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Instead of ${ingredient.name} (${ingredient.amountText})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (isMissing)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.expiredLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Missing',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.expired, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (suggestions.isEmpty)
            const Text(
              'No suitable substitute for this dish. It is best to buy this ingredient.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          for (final s in suggestions)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    s.inPantry ? Icons.check_circle_rounded : Icons.swap_horiz_rounded,
                    color: s.inPantry ? AppColors.fresh : AppColors.roseDeep,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(TextSpan(children: [
                          TextSpan(
                            text: s.rule.toDisplay,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (s.inPantry)
                            const TextSpan(
                              text: '  · in your pantry',
                              style: TextStyle(color: AppColors.fresh, fontSize: 12),
                            ),
                        ])),
                        Text(s.rule.ratio,
                            style: const TextStyle(fontSize: 13, color: AppColors.roseDeep)),
                        Text(s.rule.note,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
