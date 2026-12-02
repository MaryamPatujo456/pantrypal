import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';
import '../../logic/name_normalizer.dart';
import '../../models/ingredient.dart';
import '../../providers/inventory_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ingredient_widgets.dart';
import '../../widgets/loading_view.dart';
import '../expiry/expiry_tracker_screen.dart';
import 'add_edit_ingredient_screen.dart';
import 'ingredient_details_screen.dart';

enum _SortBy { expiry, name, newest }

/// My Pantry tab: search, filter and browse all active ingredients.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _location;
  String? _category;
  _SortBy _sort = _SortBy.expiry;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Ingredient> _apply(List<Ingredient> items) {
    final q = NameNormalizer.normalize(_query);
    final result = items.where((i) {
      if (q.isNotEmpty &&
          !i.normalizedName.contains(q) &&
          !i.name.toLowerCase().contains(_query.toLowerCase())) {
        return false;
      }
      if (_location != null && i.storageLocation != _location) return false;
      if (_category != null && i.category != _category) return false;
      return true;
    }).toList();
    switch (_sort) {
      case _SortBy.expiry:
        result.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
      case _SortBy.name:
        result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case _SortBy.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final inventory = context.watch<InventoryProvider>();
    final active = inventory.active;
    final usedCategories = AppConstants.categories
        .where((c) => active.any((i) => i.category == c.name))
        .toList();
    final items = _apply(active);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navPantry),
        actions: [
          IconButton(
            tooltip: 'Expiry tracker',
            icon: const Icon(Icons.hourglass_bottom_rounded),
            onPressed: () => pushScreen(context, const ExpiryTrackerScreen()),
          ),
          PopupMenuButton<_SortBy>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: _SortBy.expiry, child: Text('Expiring first')),
              PopupMenuItem(value: _SortBy.name, child: Text('Name (A–Z)')),
              PopupMenuItem(value: _SortBy.newest, child: Text('Recently added')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => pushScreen(context, const AddEditIngredientScreen()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'Search ingredients',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() {
                          _search.clear();
                          _query = '';
                        }),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
              children: [
                for (final loc in [null, ...AppConstants.storageLocations])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(loc ?? 'All'),
                      avatar: loc == null
                          ? null
                          : Icon(IngredientCard.locationIcon(loc), size: 16),
                      selected: _location == loc,
                      onSelected: (_) => setState(() => _location = loc),
                    ),
                  ),
              ],
            ),
          ),
          if (usedCategories.length > 1)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                children: [
                  for (final c in usedCategories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text('${c.emoji} ${c.name}'),
                        selected: _category == c.name,
                        onSelected: (sel) => setState(() => _category = sel ? c.name : null),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Expanded(child: _buildList(context, inventory, items)),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, InventoryProvider inventory, List<Ingredient> items) {
    if (inventory.isLoading) return const LoadingView(message: 'Loading your pantry...');
    if (inventory.error != null) return ErrorView(message: inventory.error!);
    if (inventory.active.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.kitchen_rounded,
            title: 'Your pantry is empty',
            message: 'Add what is in your fridge, freezer and cupboards to start tracking freshness.',
            actionLabel: 'Add Ingredient',
            onAction: () => pushScreen(context, const AddEditIngredientScreen()),
          ),
        ),
      );
    }
    if (items.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matches',
            message: 'Try a different search or clear the filters.',
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 8, AppSizes.pagePadding, 96),
      itemCount: items.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i == 0) {
          return Text(
            '${items.length} item${items.length == 1 ? '' : 's'}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          );
        }
        final item = items[i - 1];
        return IngredientCard(
          ingredient: item,
          warningDays: inventory.warningDays,
          onTap: () => pushScreen(context, IngredientDetailsScreen(ingredientId: item.id)),
        );
      },
    );
  }
}
