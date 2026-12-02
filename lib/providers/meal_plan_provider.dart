import 'dart:async';

import '../constants/app_constants.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/recipe_match.dart';
import '../repositories/meal_plan_repository.dart';
import '../utils/app_date_utils.dart';
import '../utils/error_messages.dart';
import 'user_scoped_provider.dart';

/// Weekly meal plan and budget.
class MealPlanProvider extends UserScopedProvider {
  MealPlanProvider(this._repo);

  final MealPlanRepository _repo;
  StreamSubscription<MealPlan?>? _planSub;
  StreamSubscription<BudgetRecord?>? _budgetSub;

  DateTime _weekStart = AppDateUtils.weekStart(DateTime.now());
  MealPlan? _plan;
  BudgetRecord? _budget;
  double _defaultBudget = 10000;
  bool _loading = false;

  DateTime get weekStart => _weekStart;
  String get weekId => AppDateUtils.weekId(_weekStart);
  MealPlan get plan => _plan ?? MealPlan.empty(weekId, _weekStart);
  bool get isLoading => _loading;
  double get weeklyBudget => _budget?.weeklyBudget ?? _defaultBudget;
  double get plannedCost => plan.plannedCost;
  double get remaining => weeklyBudget - plannedCost;
  bool get isCurrentWeek => AppDateUtils.weekStart(DateTime.now()) == _weekStart;
  int get plannedMealCount => plan.slots.length;

  void setDefaultBudget(double? value) {
    if (value != null) _defaultBudget = value;
  }

  @override
  void onUserChanged(String? uid) => _subscribe();

  void _subscribe() {
    _planSub?.cancel();
    _budgetSub?.cancel();
    _plan = null;
    _budget = null;
    final id = uid;
    if (id == null) {
      _loading = false;
      return;
    }
    _loading = true;
    _planSub = _repo.watchPlan(id, weekId).listen((p) {
      _plan = p;
      _loading = false;
      notifyListeners();
    }, onError: (_) {
      _loading = false;
      notifyListeners();
    });
    _budgetSub = _repo.watchBudget(id, weekId).listen((b) {
      _budget = b;
      notifyListeners();
    }, onError: (_) {});
  }

  void changeWeek(int deltaWeeks) {
    _weekStart = AppDateUtils.addDays(_weekStart, 7 * deltaWeeks);
    _subscribe();
    notifyListeners();
  }

  DateTime dateFor(int dayIndex) => AppDateUtils.addDays(_weekStart, dayIndex);

  Future<String?> _guard(Future<void> Function(String uid) action) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      await action(id);
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  Future<String?> setSlot(int day, String slot, Recipe recipe, double cost) => _guard(
        (id) => _repo.setSlot(
          id,
          weekId,
          _weekStart,
          MealPlan.key(day, slot),
          MealSlot(
            recipeId: recipe.id,
            recipeName: recipe.name,
            emoji: recipe.emoji,
            estimatedCost: cost,
          ),
        ),
      );

  Future<String?> updateSlotCost(int day, String slot, double cost) {
    final existing = plan.slotFor(day, slot);
    if (existing == null) return Future.value('Nothing planned for this meal.');
    return _guard((id) => _repo.setSlot(
        id, weekId, _weekStart, MealPlan.key(day, slot), existing.copyWith(estimatedCost: cost)));
  }

  Future<String?> clearSlot(int day, String slot) =>
      _guard((id) => _repo.clearSlot(id, weekId, MealPlan.key(day, slot)));

  Future<String?> setBudget(double budget) =>
      _guard((id) => _repo.setBudget(id, weekId, budget, plannedCost));

  /// Fills empty slots with the most affordable suitable recipes, preferring
  /// ones you can cook from your pantry. Returns how many meals were added.
  Future<int> autoFill(List<RecipeMatch> matches) async {
    final id = uid;
    if (id == null || matches.isEmpty) return 0;

    final usedCounts = <String, int>{};
    for (final s in plan.slots.values) {
      usedCounts[s.recipeId] = (usedCounts[s.recipeId] ?? 0) + 1;
    }

    final newSlots = <String, MealSlot>{};
    for (var day = 0; day < 7; day++) {
      for (final slot in AppConstants.mealSlots) {
        if (plan.slotFor(day, slot) != null) continue;
        final cats = AppConstants.slotCategories[slot]!;
        final candidates = matches.where((m) => cats.contains(m.recipe.category)).toList()
          ..sort((a, b) {
            int score(RecipeMatch m) {
              final repeat = (usedCounts[m.recipe.id] ?? 0) * 400;
              final catRank = cats.indexOf(m.recipe.category) * 150;
              return m.costToBuy.round() + repeat + catRank;
            }

            return score(a).compareTo(score(b));
          });
        if (candidates.isEmpty) continue;
        final pick = candidates.first.recipe;
        usedCounts[pick.id] = (usedCounts[pick.id] ?? 0) + 1;
        newSlots[MealPlan.key(day, slot)] = MealSlot(
          recipeId: pick.id,
          recipeName: pick.name,
          emoji: pick.emoji,
          estimatedCost: pick.estimatedCost,
        );
      }
    }
    if (newSlots.isEmpty) return 0;
    try {
      await _repo.setSlots(id, weekId, _weekStart, newSlots);
      return newSlots.length;
    } catch (_) {
      return -1;
    }
  }

  @override
  void dispose() {
    _planSub?.cancel();
    _budgetSub?.cancel();
    super.dispose();
  }
}
