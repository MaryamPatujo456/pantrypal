import 'package:flutter/foundation.dart';

import '../logic/recipe_matcher.dart';
import '../logic/substitution_engine.dart';
import '../models/ingredient.dart';
import '../models/recipe.dart';
import '../models/recipe_match.dart';
import '../repositories/recipe_repository.dart';

/// Loads recipes and substitution rules, and holds the search filters.
class RecipeProvider extends ChangeNotifier {
  RecipeProvider(this._repo) {
    load();
  }

  final RecipeRepository _repo;

  List<Recipe> _recipes = [];
  SubstitutionEngine _engine = const SubstitutionEngine([]);
  bool _loading = true;
  String? _error;

  // Filters
  String _query = '';
  String? _category;
  int? _maxMinutes;
  String? _difficulty;
  bool _dietOnly = false;

  bool get isLoading => _loading;
  String? get error => _error;
  List<Recipe> get recipes => _recipes;
  SubstitutionEngine get substitutions => _engine;

  String get query => _query;
  String? get category => _category;
  int? get maxMinutes => _maxMinutes;
  String? get difficulty => _difficulty;
  bool get dietOnly => _dietOnly;
  bool get hasFilters =>
      _query.isNotEmpty || _category != null || _maxMinutes != null || _difficulty != null || _dietOnly;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _recipes = await _repo.getRecipes();
      _engine = SubstitutionEngine(await _repo.getSubstitutions());
    } catch (e) {
      _error = 'Could not load recipes. Please restart the app.';
      debugPrint('Recipe load failed: $e');
    }
    _loading = false;
    notifyListeners();
  }

  void setQuery(String v) {
    _query = v.trim().toLowerCase();
    notifyListeners();
  }

  void setCategory(String? v) {
    _category = v;
    notifyListeners();
  }

  void setMaxMinutes(int? v) {
    _maxMinutes = v;
    notifyListeners();
  }

  void setDifficulty(String? v) {
    _difficulty = v;
    notifyListeners();
  }

  void setDietOnly(bool v) {
    _dietOnly = v;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _category = null;
    _maxMinutes = null;
    _difficulty = null;
    _dietOnly = false;
    notifyListeners();
  }

  bool passesFilters(Recipe r, List<String> diet) {
    if (_query.isNotEmpty &&
        !r.name.toLowerCase().contains(_query) &&
        !r.cuisine.toLowerCase().contains(_query) &&
        !r.ingredients.any((i) => i.normalizedName.contains(_query))) {
      return false;
    }
    if (_category != null && r.category != _category) return false;
    if (_maxMinutes != null && r.totalMinutes > _maxMinutes!) return false;
    if (_difficulty != null && r.difficulty != _difficulty) return false;
    if (_dietOnly && !r.fitsDiet(diet)) return false;
    return true;
  }

  List<Recipe> filtered(List<String> diet) =>
      _recipes.where((r) => passesFilters(r, diet)).toList();

  Recipe? byId(String id) {
    for (final r in _recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Same recipe all day, a new one tomorrow.
  Recipe? get recipeOfTheDay {
    if (_recipes.isEmpty) return null;
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    return _recipes[dayOfYear % _recipes.length];
  }

  List<RecipeMatch> matchAll(List<Ingredient> pantry, Set<String> staples) =>
      RecipeMatcher.matchAll(_recipes, pantry, staples);

  RecipeMatch matchFor(Recipe recipe, List<Ingredient> pantry, Set<String> staples) =>
      RecipeMatcher.match(recipe, pantry, staples);
}
