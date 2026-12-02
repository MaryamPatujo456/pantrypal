import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../logic/unit_converter.dart';
import '../../models/grocery_item.dart';
import '../../providers/grocery_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_view.dart';
import 'grocery_item_sheet.dart';

/// Smart grocery list: pending items grouped by category, purchased below.
class GroceryScreen extends StatefulWidget {
  const GroceryScreen({super.key});

  @override
  State<GroceryScreen> createState() => _GroceryScreenState();
}

class _GroceryScreenState extends State<GroceryScreen> {
  bool _showPurchased = true;

  @override
  Widget build(BuildContext context) {
    final grocery = context.watch<GroceryProvider>();
    final pending = grocery.pending;
    final purchased = grocery.purchased;

    return Scaffold(
      appBar: AppBar(title: const Text('Grocery List')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showGroceryItemSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add item'),
      ),
      body: Builder(builder: (context) {
        if (grocery.isLoading) return const LoadingView(message: 'Loading your list...');
        if (grocery.error != null) return ErrorView(message: grocery.error!);
        if (grocery.items.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              child: EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: 'Your grocery list is empty',
                message:
                    'Add items yourself, or tap "Add missing to grocery list" on any recipe.',
                actionLabel: 'Add Item',
                onAction: () => showGroceryItemSheet(context),
              ),
            ),
          );
        }
        final groups = grocery.grouped(pending);
        return ListView(
          padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, 100),
          children: [
            _SummaryCard(
              pendingCount: pending.length,
              purchasedCount: purchased.length,
              cost: grocery.pendingCost,
            ),
            const SizedBox(height: AppSizes.lg),
            if (pending.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSizes.lg),
                child: Text('🎉 All done! Everything on your list is purchased.',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${AppConstants.categoryByName(entry.key).emoji}  ${entry.key}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              AppCard(
                padding: EdgeInsets.zero,
                margin: const EdgeInsets.only(bottom: AppSizes.md),
                child: Column(
                  children: [for (final item in entry.value) _GroceryTile(item: item)],
                ),
              ),
            ],
            if (purchased.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textDark,
                        alignment: Alignment.centerLeft,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => setState(() => _showPurchased = !_showPurchased),
                      icon: Icon(_showPurchased
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded),
                      label: Text('Purchased (${purchased.length})'),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Purchased items',
                    onSelected: (v) => v == 'pantry' ? _moveToPantry(context) : _clear(context),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'pantry', child: Text('Add all to my pantry')),
                      PopupMenuItem(value: 'clear', child: Text('Clear purchased')),
                    ],
                  ),
                ],
              ),
              if (_showPurchased) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.sageLight,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.kitchen_rounded, color: AppColors.sageDeep),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('Back from shopping? Move purchased items into your pantry.',
                            style: TextStyle(fontSize: 13)),
                      ),
                      TextButton(
                        onPressed: () => _moveToPantry(context),
                        child: const Text('Move'),
                      ),
                    ],
                  ),
                ),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(children: [for (final i in purchased) _GroceryTile(item: i)]),
                ),
              ],
            ],
          ],
        );
      }),
    );
  }

  Future<void> _moveToPantry(BuildContext context) async {
    final grocery = context.read<GroceryProvider>();
    final ok = await ConfirmDialog.show(
      context,
      title: 'Move to pantry?',
      message: '${grocery.purchased.length} purchased items will be added to your pantry '
          'with a suggested expiry date. You can edit each item afterwards.',
      confirmLabel: 'Move',
    );
    if (!ok || !context.mounted) return;
    final moved = await grocery.movePurchasedToPantry(context.read<InventoryProvider>());
    if (!context.mounted) return;
    showSnack(
      context,
      moved < 0 ? 'Something went wrong. Please try again.' : 'Moved $moved items to your pantry 🧺',
      isError: moved < 0,
    );
  }

  Future<void> _clear(BuildContext context) async {
    final grocery = context.read<GroceryProvider>();
    final ok = await ConfirmDialog.show(
      context,
      title: 'Clear purchased items?',
      message: 'This removes ${grocery.purchased.length} purchased items from the list.',
      confirmLabel: 'Clear',
      isDestructive: true,
    );
    if (!ok || !context.mounted) return;
    final error = await grocery.clearPurchased();
    if (!context.mounted) return;
    showSnack(context, error ?? 'Purchased items cleared', isError: error != null);
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.pendingCount, required this.purchasedCount, required this.cost});

  final int pendingCount;
  final int purchasedCount;
  final double cost;

  @override
  Widget build(BuildContext context) {
    final total = pendingCount + purchasedCount;
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: total == 0 ? 0 : purchasedCount / total,
                  strokeWidth: 6,
                  color: AppColors.roseDeep,
                  backgroundColor: AppColors.white,
                ),
                Text('$purchasedCount/$total',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$pendingCount item${pendingCount == 1 ? '' : 's'} to buy',
                    style: Theme.of(context).textTheme.titleMedium),
                Text('Estimated total: ${formatMoney(cost)}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroceryTile extends StatelessWidget {
  const _GroceryTile({required this.item});

  final GroceryItem item;

  @override
  Widget build(BuildContext context) {
    final grocery = context.read<GroceryProvider>();
    final subtitleParts = [
      '${UnitConverter.format(item.quantity)} ${item.unit}',
      if (item.estimatedPrice > 0) formatMoney(item.estimatedPrice),
      if (item.sourceRecipeName != null) 'for ${item.sourceRecipeName}',
    ];
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.expiredLight,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.expired),
      ),
      confirmDismiss: (_) => ConfirmDialog.show(
        context,
        title: 'Remove ${item.name}?',
        message: 'This removes the item from your grocery list.',
        confirmLabel: 'Remove',
        isDestructive: true,
      ),
      onDismissed: (_) async {
        final error = await grocery.delete(item);
        if (error != null && context.mounted) showSnack(context, error, isError: true);
      },
      child: ListTile(
        onTap: () => showGroceryItemSheet(context, existing: item),
        leading: Checkbox(
          value: item.isPurchased,
          activeColor: AppColors.sage,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          onChanged: (_) async {
            final error = await grocery.togglePurchased(item);
            if (error != null && context.mounted) showSnack(context, error, isError: true);
          },
        ),
        title: Text(
          item.name,
          style: TextStyle(
            decoration: item.isPurchased ? TextDecoration.lineThrough : null,
            color: item.isPurchased ? AppColors.textMuted : AppColors.textDark,
          ),
        ),
        subtitle: Text(subtitleParts.join(' · '),
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textMuted),
      ),
    );
  }
}
