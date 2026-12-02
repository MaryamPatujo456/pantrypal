import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../models/ingredient.dart';
import '../../providers/inventory_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ingredient_widgets.dart';
import '../inventory/ingredient_details_screen.dart';
import '../settings/settings_screen.dart';

/// Ingredients grouped by freshness: expired, expiring soon, fresh.
class ExpiryTrackerScreen extends StatelessWidget {
  const ExpiryTrackerScreen({super.key, this.initialTab = 1});

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final inventory = context.watch<InventoryProvider>();
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Expiry Tracker'),
          actions: [
            IconButton(
              tooltip: 'Reminder settings',
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: () => pushScreen(context, const SettingsScreen()),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Expired (${inventory.expired.length})'),
              Tab(text: 'Soon (${inventory.expiringSoon.length})'),
              Tab(text: 'Fresh (${inventory.fresh.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ExpiryList(
              items: inventory.expired,
              emptyIcon: Icons.celebration_outlined,
              emptyTitle: 'Nothing expired',
              emptyMessage: 'Wonderful! No food has gone to waste.',
              hint: 'These items are past their expiry date. Discard them, or mark as used if still fine.',
            ),
            _ExpiryList(
              items: inventory.expiringSoon,
              emptyIcon: Icons.check_circle_outline_rounded,
              emptyTitle: 'Nothing expiring soon',
              emptyMessage: 'No items expire in the next ${inventory.warningDays} days.',
              hint: 'Use these within ${inventory.warningDays} days. Tap "Recipes" on an item to find ideas.',
            ),
            _ExpiryList(
              items: inventory.fresh,
              emptyIcon: Icons.eco_outlined,
              emptyTitle: 'No fresh items',
              emptyMessage: 'Add ingredients to your pantry to see them here.',
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiryList extends StatelessWidget {
  const _ExpiryList({
    required this.items,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.hint,
  });

  final List<Ingredient> items;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final inventory = context.read<InventoryProvider>();
    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(icon: emptyIcon, title: emptyTitle, message: emptyMessage),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      children: [
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(hint!, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IngredientCard(
              ingredient: item,
              warningDays: inventory.warningDays,
              onTap: () => pushScreen(context, IngredientDetailsScreen(ingredientId: item.id)),
              trailing: PopupMenuButton<String>(
                tooltip: 'Actions',
                onSelected: (action) => _handle(context, item, action),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'used', child: Text('Mark as used')),
                  PopupMenuItem(value: 'discard', child: Text('Discard')),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _handle(BuildContext context, Ingredient item, String action) async {
    final inventory = context.read<InventoryProvider>();
    if (action == 'discard') {
      final ok = await ConfirmDialog.show(
        context,
        title: 'Discard ${item.name}?',
        message: 'It will be counted as food waste in your statistics.',
        confirmLabel: 'Discard',
        isDestructive: true,
      );
      if (!ok || !context.mounted) return;
    }
    final error = await inventory.setStatus(
      item,
      action == 'used' ? IngredientStatus.used : IngredientStatus.discarded,
    );
    if (!context.mounted) return;
    showSnack(
      context,
      error ?? (action == 'used' ? '${item.name} marked as used 🎉' : '${item.name} discarded'),
      isError: error != null,
    );
  }
}
