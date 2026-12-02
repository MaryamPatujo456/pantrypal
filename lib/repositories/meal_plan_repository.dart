import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/meal_plan.dart';
import 'firestore_refs.dart';

class MealPlanRepository {
  DocumentReference<Map<String, dynamic>> _plan(String uid, String weekId) =>
      FirestoreRefs.sub(uid, FirestoreRefs.mealPlans).doc(weekId);

  DocumentReference<Map<String, dynamic>> _budget(String uid, String weekId) =>
      FirestoreRefs.sub(uid, FirestoreRefs.budgetRecords).doc(weekId);

  Stream<MealPlan?> watchPlan(String uid, String weekId) => _plan(uid, weekId).snapshots().map(
        (d) => d.exists && d.data() != null ? MealPlan.fromMap(d.id, d.data()!) : null,
      );

  Stream<BudgetRecord?> watchBudget(String uid, String weekId) =>
      _budget(uid, weekId).snapshots().map(
            (d) => d.exists && d.data() != null ? BudgetRecord.fromMap(d.id, d.data()!) : null,
          );

  /// merge: true deep-merges the nested slots map, so other slots are kept.
  Future<void> setSlot(String uid, String weekId, DateTime weekStart, String key, MealSlot slot) =>
      _plan(uid, weekId).set({
        ...MealPlan.headerMap(weekStart),
        'slots': {key: slot.toMap()},
      }, SetOptions(merge: true));

  Future<void> setSlots(
    String uid,
    String weekId,
    DateTime weekStart,
    Map<String, MealSlot> slots,
  ) =>
      _plan(uid, weekId).set({
        ...MealPlan.headerMap(weekStart),
        'slots': slots.map((k, v) => MapEntry(k, v.toMap())),
      }, SetOptions(merge: true));

  Future<void> clearSlot(String uid, String weekId, String key) =>
      _plan(uid, weekId).update({'slots.$key': FieldValue.delete()});

  Future<void> setBudget(String uid, String weekId, double budget, double plannedCost) =>
      _budget(uid, weekId).set({
        'weeklyBudget': budget,
        'plannedCost': plannedCost,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
}
