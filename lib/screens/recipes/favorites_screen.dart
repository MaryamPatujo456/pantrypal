import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/recipe_widgets.dart';
import 'recipe_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final recipes = context.watch<RecipeProvider>();
    final inventory = context.watch<InventoryProvider>();
    final settings = context.watch<SettingsProvider>();
    final list = recipes.recipes.where((r) => favorites.isFavorite(r.id)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorite Recipes')),
      body: list.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.favorite_border_rounded,
                  title: 'No favorites yet',
                  message: 'Tap the heart on any recipe to save it here.',
                  actionLabel: 'Browse Recipes',
                  onAction: () {
                    context.read<NavigationProvider>().goTo(NavigationProvider.recipes);
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSizes.pagePadding),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final recipe = list[i];
                return RecipeListTile(
                  recipe: recipe,
                  match: recipes.matchFor(recipe, inventory.active, settings.normalizedStaples),
                  onTap: () => pushScreen(context, RecipeDetailsScreen(recipeId: recipe.id)),
                  trailing: IconButton(
                    tooltip: 'Remove from favorites',
                    icon: const Icon(Icons.favorite_rounded, color: AppColors.rose),
                    onPressed: () async {
                      final error = await favorites.toggle(recipe.id);
                      if (!context.mounted) return;
                      showSnack(context, error ?? 'Removed from favorites', isError: error != null);
                    },
                  ),
                );
              },
            ),
    );
  }
}
