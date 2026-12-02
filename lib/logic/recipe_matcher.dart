import '../models/ingredient.dart';
import '../models/recipe.dart';
import '../models/recipe_match.dart';
import 'name_normalizer.dart';
import 'unit_converter.dart';

/// "Cook With What You Have": compares recipes against the pantry.
/// Pure Dart (no Flutter or Firebase), so it is easy to unit test.
class RecipeMatcher {
  RecipeMatcher._();

  /// [staples] are normalized names the user always has (salt, water...).
  static RecipeMatch match(Recipe recipe, List<Ingredient> pantry, Set<String> staples) {
    // Only active, unexpired items count as "available".
    final usable = pantry.where((i) => i.isActive && !i.isExpired).toList();

    final available = <RecipeIngredient>[];
    final missing = <RecipeIngredient>[];
    final low = <RecipeIngredient>[];

    for (final ri in recipe.ingredients) {
      if (staples.any((s) => NameNormalizer.matches(s, ri.normalizedName))) {
        available.add(ri);
        continue;
      }
      final inPantry =
          usable.where((p) => NameNormalizer.matches(p.normalizedName, ri.normalizedName)).toList();

      if (inPantry.isEmpty) {
        if (!ri.optional) missing.add(ri);
        continue;
      }
      available.add(ri);

      // Quantity check where units are comparable (e.g. 200 g vs 1 kg).
      double total = 0;
      var comparable = false;
      for (final p in inPantry) {
        final converted = UnitConverter.convert(p.quantity, p.unit, ri.unit);
        if (converted != null) {
          total += converted;
          comparable = true;
        }
      }
      if (comparable && total < ri.quantity) low.add(ri);
    }

    return RecipeMatch(recipe: recipe, available: available, missing: missing, lowQuantity: low);
  }

  /// Matches every recipe, best matches first.
  static List<RecipeMatch> matchAll(
    List<Recipe> recipes,
    List<Ingredient> pantry,
    Set<String> staples,
  ) {
    final results = recipes.map((r) => match(r, pantry, staples)).toList();
    results.sort((a, b) {
      final byMissing = a.missing.length.compareTo(b.missing.length);
      if (byMissing != 0) return byMissing;
      return b.matchPercent.compareTo(a.matchPercent);
    });
    return results;
  }
}
