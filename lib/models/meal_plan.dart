import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/firestore_utils.dart';

/// One planned meal (e.g. Tuesday lunch).
class MealSlot {
  const MealSlot({
    required this.recipeId,
    required this.recipeName,
    required this.emoji,
    required this.estimatedCost,
  });

  final String recipeId;
  final String recipeName;
  final String emoji;
  final double estimatedCost; // user-adjustable estimate

  Map<String, dynamic> toMap() => {
        'recipeId': recipeId,
        'recipeName': recipeName,
        'emoji': emoji,
        'estimatedCost': estimatedCost,
      };

  factory MealSlot.fromMap(Map<String, dynamic> map) => MealSlot(
        recipeId: (map['recipeId'] as String?) ?? '',
        recipeName: (map['recipeName'] as String?) ?? '',
        emoji: (map['emoji'] as String?) ?? '🍽️',
        estimatedCost: doubleFrom(map['estimatedCost']),
      );

  MealSlot copyWith({double? estimatedCost}) => MealSlot(
        recipeId: recipeId,
        recipeName: recipeName,
        emoji: emoji,
        estimatedCost: estimatedCost ?? this.estimatedCost,
      );
}

/// A week's plan. Stored at users/{uid}/meal_plans/{weekId}.
/// Slots are keyed "dayIndex_slot", e.g. "1_lunch" for Tuesday lunch.
class MealPlan {
  const MealPlan({required this.weekId, required this.weekStart, required this.slots});

  final String weekId;
  final DateTime weekStart;
  final Map<String, MealSlot> slots;

  static String key(int dayIndex, String slot) => '${dayIndex}_$slot';

  MealSlot? slotFor(int dayIndex, String slot) => slots[key(dayIndex, slot)];

  double get plannedCost => slots.values.fold(0.0, (sum, s) => sum + s.estimatedCost);

  double costForDay(int dayIndex) => slots.entries
      .where((e) => e.key.startsWith('${dayIndex}_'))
      .fold(0.0, (sum, e) => sum + e.value.estimatedCost);

  factory MealPlan.empty(String weekId, DateTime weekStart) =>
      MealPlan(weekId: weekId, weekStart: weekStart, slots: const {});

  factory MealPlan.fromMap(String id, Map<String, dynamic> map) {
    final raw = map['slots'] is Map ? map['slots'] as Map : const {};
    final slots = <String, MealSlot>{};
    raw.forEach((k, v) {
      if (v is Map) slots[k.toString()] = MealSlot.fromMap(Map<String, dynamic>.from(v));
    });
    return MealPlan(
      weekId: id,
      weekStart: dateFrom(map['weekStart']) ?? DateTime.now(),
      slots: slots,
    );
  }

  static Map<String, dynamic> headerMap(DateTime weekStart) => {
        'weekStart': Timestamp.fromDate(weekStart),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}

/// Weekly budget. Stored at users/{uid}/budget_records/{weekId}.
class BudgetRecord {
  const BudgetRecord({required this.weekId, required this.weeklyBudget});

  final String weekId;
  final double weeklyBudget;

  factory BudgetRecord.fromMap(String id, Map<String, dynamic> map) =>
      BudgetRecord(weekId: id, weeklyBudget: doubleFrom(map['weeklyBudget']));
}
