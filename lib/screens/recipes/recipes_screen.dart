import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../models/recipe_match.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/recipe_widgets.dart';
import 'favorites_screen.dart';
import 'recipe_details_screen.dart';

/// Recipes tab: browse/search/filter, plus "Cook With What You Have".
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: context.read<RecipeProvider>().query);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipes = context.watch<RecipeProvider>();
    // Keep the search box in sync when another screen sets the query.
    if (_search.text.trim().toLowerCase() != recipes.query) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _search.text.trim().toLowerCase() != recipes.query) {
          _search.text = recipes.query;
        }
      });
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Recipes'),
          actions: [
            IconButton(
              tooltip: 'Favorite recipes',
              icon: const Icon(Icons.favorite_border_rounded),
              onPressed: () => pushScreen(context, const FavoritesScreen()),
            ),
          ],
          bottom: const TabBar(
            tabs: [Tab(text: 'Discover'), Tab(text: 'Cook With What You Have')],
          ),
        ),
        body: recipes.isLoading
            ? const LoadingView(message: 'Loading recipes...')
            : recipes.error != null
                ? ErrorView(message: recipes.error!, onRetry: recipes.load)
                : TabBarView(
                    children: [
                      _DiscoverTab(search: _search),
                      const _CookWithTab(),
                    ],
                  ),
      ),
    );
  }
}

class _DiscoverTab extends StatelessWidget {
  const _DiscoverTab({required this.search});

  final TextEditingController search;

  @override
  Widget build(BuildContext context) {
    final recipes = context.watch<RecipeProvider>();
    final inventory = context.watch<InventoryProvider>();
    final settings = context.watch<SettingsProvider>();
    final diet = context.watch<AuthProvider>().profile?.dietaryPreferences ?? const <String>[];
    final list = recipes.filtered(diet);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 12, AppSizes.pagePadding, 0),
            child: TextField(
              controller: search,
              onChanged: recipes.setQuery,
              decoration: InputDecoration(
                hintText: 'Search recipes or ingredients',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: recipes.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          search.clear();
                          recipes.setQuery('');
                        },
                      ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 8, AppSizes.pagePadding, 0),
              children: [
                for (final c in [null, ...AppConstants.recipeCategories])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c ?? 'All'),
                      selected: recipes.category == c,
                      onSelected: (_) => recipes.setCategory(c),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
              children: [
                _FilterMenu<int>(
                  label: recipes.maxMinutes == null ? 'Any time' : '≤ ${recipes.maxMinutes} min',
                  active: recipes.maxMinutes != null,
                  icon: Icons.schedule_rounded,
                  options: const {
                    'Any time': null,
                    '15 min or less': 15,
                    '30 min or less': 30,
                    '1 hour or less': 60,
                  },
                  onSelected: recipes.setMaxMinutes,
                ),
                const SizedBox(width: 8),
                _FilterMenu<String>(
                  label: recipes.difficulty ?? 'Any level',
                  active: recipes.difficulty != null,
                  icon: Icons.signal_cellular_alt_rounded,
                  options: {'Any level': null, for (final d in AppConstants.difficulties) d: d},
                  onSelected: recipes.setDifficulty,
                ),
                const SizedBox(width: 8),
                if (diet.isNotEmpty)
                  FilterChip(
                    label: const Text('Fits my diet'),
                    avatar: const Icon(Icons.spa_outlined, size: 16),
                    selected: recipes.dietOnly,
                    onSelected: recipes.setDietOnly,
                  ),
                if (recipes.hasFilters)
                  TextButton(onPressed: () {
                    search.clear();
                    recipes.clearFilters();
                  }, child: const Text('Clear')),
              ],
            ),
          ),
        ),
        if (list.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No recipes found',
                message: 'Try a different search or clear some filters.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 8, AppSizes.pagePadding, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 224,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final recipe = list[i];
                  final match =
                      recipes.matchFor(recipe, inventory.active, settings.normalizedStaples);
                  return RecipeCard(
                    recipe: recipe,
                    match: match,
                    onTap: () => pushScreen(context, RecipeDetailsScreen(recipeId: recipe.id)),
                  );
                },
                childCount: list.length,
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.label,
    required this.active,
    required this.icon,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final bool active;
  final IconData icon;
  final Map<String, T?> options; // label -> value (null = no filter)
  final void Function(T?) onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (label) => onSelected(options[label]),
      itemBuilder: (_) => options.keys
          .map((label) => PopupMenuItem<String>(value: label, child: Text(label)))
          .toList(),
      child: Chip(
        avatar: Icon(icon, size: 16, color: active ? AppColors.roseDeep : AppColors.textMuted),
        label: Text(label),
        backgroundColor: active ? AppColors.roseLight : AppColors.white,
      ),
    );
  }
}

class _CookWithTab extends StatelessWidget {
  const _CookWithTab();

  @override
  Widget build(BuildContext context) {
    final recipes = context.watch<RecipeProvider>();
    final inventory = context.watch<InventoryProvider>();
    final settings = context.watch<SettingsProvider>();

    if (inventory.active.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.kitchen_rounded,
            title: 'Your pantry is empty',
            message: 'Add ingredients in My Pantry and PantryPal will show what you can cook.',
          ),
        ),
      );
    }

    final matches = recipes.matchAll(inventory.active, settings.normalizedStaples);
    final ready = matches.where((m) => m.level == MatchLevel.ready).toList();
    final almost = matches.where((m) => m.level == MatchLevel.almost).toList();
    final more = matches.where((m) => m.level == MatchLevel.needShopping).toList();

    return ListView(
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      children: [
        Text(
          'Matched against ${inventory.active.length - inventory.expired.length} fresh items in your pantry. '
          'Staples like ${settings.staples.take(3).join(', ')} are assumed (change in Settings).',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: AppSizes.md),
        _MatchSection(
          title: 'Ready to cook',
          subtitle: 'You have every ingredient',
          color: AppColors.fresh,
          icon: Icons.check_circle_rounded,
          matches: ready,
          emptyText: 'No recipe is fully covered yet.',
        ),
        _MatchSection(
          title: 'Almost there',
          subtitle: 'Missing only 1–2 ingredients',
          color: AppColors.expiringSoon,
          icon: Icons.timelapse_rounded,
          matches: almost,
          emptyText: 'Nothing is 1–2 ingredients away.',
        ),
        _MatchSection(
          title: 'Need some shopping',
          subtitle: 'Missing 3 or more ingredients',
          color: AppColors.roseDeep,
          icon: Icons.shopping_basket_outlined,
          matches: more,
          emptyText: 'Nothing here.',
          initiallyCollapsed: true,
        ),
      ],
    );
  }
}

class _MatchSection extends StatefulWidget {
  const _MatchSection({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.matches,
    required this.emptyText,
    this.initiallyCollapsed = false,
  });

  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;
  final List<RecipeMatch> matches;
  final String emptyText;
  final bool initiallyCollapsed;

  @override
  State<_MatchSection> createState() => _MatchSectionState();
}

class _MatchSectionState extends State<_MatchSection> {
  late bool _collapsed = widget.initiallyCollapsed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _collapsed = !_collapsed),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(widget.icon, color: widget.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${widget.title} (${widget.matches.length})',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(widget.subtitle,
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(_collapsed ? Icons.expand_more_rounded : Icons.expand_less_rounded,
                      color: AppColors.textMuted),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (!_collapsed)
            if (widget.matches.isEmpty)
              Text(widget.emptyText, style: const TextStyle(color: AppColors.textMuted))
            else
              for (final m in widget.matches)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RecipeListTile(
                    recipe: m.recipe,
                    match: m,
                    subtitle: m.missing.isEmpty
                        ? 'All ${m.requiredCount} ingredients available'
                        : 'Need: ${m.missing.map((i) => i.name).join(', ')}',
                    onTap: () => pushScreen(context, RecipeDetailsScreen(recipeId: m.recipe.id)),
                  ),
                ),
        ],
      ),
    );
  }
}
