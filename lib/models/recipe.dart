import '../constants/ingredient_catalog.dart';
import '../logic/name_normalizer.dart';
import '../logic/unit_converter.dart';

/// One ingredient line in a recipe.
class RecipeIngredient {
  const RecipeIngredient({
    required this.name,
    required this.normalizedName,
    required this.quantity,
    required this.unit,
    this.estimatedPrice = 0,
    this.optional = false,
  });

  final String name;
  final String normalizedName;
  final double quantity;
  final String unit;
  final double estimatedPrice; // estimated cost of this amount, in Rs
  final bool optional;

  String get amountText => '${UnitConverter.format(quantity)} $unit';

  String get category => IngredientCatalog.categoryFor(normalizedName);

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String;
    return RecipeIngredient(
      name: name,
      normalizedName: NameNormalizer.normalize(name),
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String,
      estimatedPrice: (json['price'] as num?)?.toDouble() ?? 0,
      optional: (json['optional'] as bool?) ?? false,
    );
  }
}

/// A recipe from the recipe data source (local JSON today, an API later).
class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.cuisine,
    required this.difficulty,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.servings,
    required this.emoji,
    required this.tags,
    required this.ingredients,
    required this.steps,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final String cuisine;
  final String difficulty;
  final int prepMinutes;
  final int cookMinutes;
  final int servings;
  final String emoji;
  final List<String> tags; // e.g. baking, curry, raw, drink - used by substitutions
  final List<RecipeIngredient> ingredients;
  final List<String> steps;
  final String? imageUrl;

  int get totalMinutes => prepMinutes + cookMinutes;

  double get estimatedCost =>
      ingredients.where((i) => !i.optional).fold(0.0, (sum, i) => sum + i.estimatedPrice);

  bool get isVegetarian => !ingredients.any(
        (i) => i.category == 'Meat & Poultry' || i.category == 'Seafood',
      );
  bool get isEggFree => !ingredients.any((i) => i.normalizedName == 'egg');
  bool get isDairyFree => !ingredients.any(
        (i) => i.category == 'Dairy & Eggs' && i.normalizedName != 'egg',
      );

  /// True if the recipe suits all of the user's dietary preferences.
  bool fitsDiet(List<String> preferences) {
    for (final p in preferences) {
      if (p == 'Vegetarian' && !isVegetarian) return false;
      if (p == 'Egg-free' && !isEggFree) return false;
      if (p == 'Dairy-free' && !isDairyFree) return false;
    }
    return true;
  }

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        category: json['category'] as String,
        cuisine: json['cuisine'] as String,
        difficulty: json['difficulty'] as String,
        prepMinutes: (json['prepMinutes'] as num).toInt(),
        cookMinutes: (json['cookMinutes'] as num).toInt(),
        servings: (json['servings'] as num).toInt(),
        emoji: json['emoji'] as String,
        tags: (json['tags'] as List).map((e) => e.toString()).toList(),
        ingredients: (json['ingredients'] as List)
            .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
            .toList(),
        steps: (json['steps'] as List).map((e) => e.toString()).toList(),
        imageUrl: json['imageUrl'] as String?,
      );
}
