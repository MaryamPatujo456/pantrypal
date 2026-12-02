import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../models/ingredient.dart';
import '../../providers/inventory_provider.dart';
import '../../utils/app_date_utils.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/charts.dart';
import '../../widgets/section_header.dart';
import '../expiry/expiry_tracker_screen.dart';

/// Food waste reduction dashboard.
class WasteStatsScreen extends StatelessWidget {
  const WasteStatsScreen({super.key});

  double _sum(Iterable<Ingredient> items) => items.fold(0.0, (s, i) => s + i.estimatedPrice);

  @override
  Widget build(BuildContext context) {
    final inventory = context.watch<InventoryProvider>();
    final textTheme = Theme.of(context).textTheme;

    final used = inventory.used;
    final discarded = inventory.discarded;
    final expired = inventory.expired;
    final usedInTime =
        used.where((i) => i.usedAt == null || !i.usedAt!.isAfter(AppDateUtils.addDays(i.expiryDate, 1)));
    final moneySaved = _sum(usedInTime);
    final wastedValue = _sum(discarded) + _sum(expired);
    final finished = used.length + discarded.length + expired.length;
    final rate = finished == 0 ? 0.0 : used.length / finished;

    // Items used per month, last 6 months.
    final now = DateTime.now();
    final months = [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i)];
    final monthly = [
      for (final m in months)
        BarDatum(
          label: AppDateUtils.formatMonth(m),
          value: used
              .where((i) => i.usedAt != null && i.usedAt!.year == m.year && i.usedAt!.month == m.month)
              .length
              .toDouble(),
        ),
    ];

    // Waste by category.
    final wasteByCategory = <String, int>{};
    for (final i in [...discarded, ...expired]) {
      wasteByCategory[i.category] = (wasteByCategory[i.category] ?? 0) + 1;
    }
    final topWaste = wasteByCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final segments = [
      DonutSegment(value: used.length.toDouble(), color: AppColors.sage, label: 'Used in time'),
      DonutSegment(value: expired.length.toDouble(), color: AppColors.expiringSoon, label: 'Expired in pantry'),
      DonutSegment(value: discarded.length.toDouble(), color: AppColors.expired, label: 'Discarded'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Food Waste Stats')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          // Hero: reduction rate
          AppCard(
            child: Row(
              children: [
                DonutChart(
                  segments: segments,
                  size: 140,
                  centerTitle: finished == 0 ? '–' : '${(rate * 100).round()}%',
                  centerSubtitle: 'used in time',
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(child: ChartLegend(segments: segments)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            finished == 0
                ? 'Mark items as used or discarded to see your waste statistics.'
                : rate >= 0.8
                    ? 'Amazing! You use most of what you buy. 🌱'
                    : rate >= 0.5
                        ? 'Good progress. Check the expiry tracker to save even more.'
                        : 'Lots of food is going to waste. Try planning meals around items expiring soon.',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: AppSizes.lg),

          // Money
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Estimated money saved',
                  value: formatMoney(moneySaved),
                  icon: Icons.savings_outlined,
                  color: AppColors.sageDeep,
                  background: AppColors.sageLight,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  label: 'Value wasted',
                  value: formatMoney(wastedValue),
                  icon: Icons.money_off_rounded,
                  color: AppColors.expired,
                  background: AppColors.expiredLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.2,
            children: [
              StatTile(
                label: 'Items in inventory',
                value: '${inventory.active.length}',
                icon: Icons.kitchen_rounded,
                color: AppColors.roseDeep,
                background: AppColors.roseLight,
              ),
              StatTile(
                label: 'Expiring soon',
                value: '${inventory.expiringSoon.length}',
                icon: Icons.schedule_rounded,
                color: AppColors.expiringSoon,
                background: AppColors.expiringSoonLight,
                onTap: () => pushScreen(context, const ExpiryTrackerScreen(initialTab: 1)),
              ),
              StatTile(
                label: 'Used successfully',
                value: '${used.length}',
                icon: Icons.check_circle_outline_rounded,
                color: AppColors.fresh,
                background: AppColors.freshLight,
              ),
              StatTile(
                label: 'Expired / discarded',
                value: '${expired.length + discarded.length}',
                icon: Icons.delete_outline_rounded,
                color: AppColors.expired,
                background: AppColors.expiredLight,
                onTap: () => pushScreen(context, const ExpiryTrackerScreen(initialTab: 0)),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),

          const SectionHeader(title: 'Ingredients used per month'),
          AppCard(child: SimpleBarChart(data: monthly, color: AppColors.sage, highlightIndex: 5)),
          const SizedBox(height: AppSizes.lg),

          if (topWaste.isNotEmpty) ...[
            const SectionHeader(title: 'Most wasted categories'),
            AppCard(
              child: Column(
                children: [
                  for (final e in topWaste.take(4))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Text(AppConstants.categoryByName(e.key).emoji,
                              style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(e.key)),
                          Text('${e.value} item${e.value == 1 ? '' : 's'}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.lg),
          ],

          const SectionHeader(title: 'Tips to waste less'),
          AppCard(
            color: AppColors.sageLight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final tip in const [
                  'Plan meals around items in "Expiring soon" first.',
                  'Store herbs upright in a glass of water in the fridge.',
                  'Freeze bread and leftover cooked rice before they spoil.',
                  'Shop with your grocery list to avoid buying duplicates.',
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('🌿  '),
                        Expanded(child: Text(tip, style: textTheme.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Money figures are estimates based on the prices you entered for each item.',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
