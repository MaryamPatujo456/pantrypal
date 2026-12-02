import 'recipe.dart';

enum MatchLevel { ready, almost, needShopping }

/// Result of comparing one recipe with the user's pantry.
class RecipeMatch {
  const RecipeMatch({
    required this.recipe,
    required this.available,
    required this.missing,
    required this.lowQuantity,
  });

  final Recipe recipe;
  final List<RecipeIngredient> available;
  final List<RecipeIngredient> missing; // required items not in the pantry
  final List<RecipeIngredient> lowQuantity; // in pantry, but maybe not enough

  int get requiredCount => available.length + missing.length;

  double get matchPercent => requiredCount == 0 ? 1 : available.length / requiredCount;

  MatchLevel get level {
    if (missing.isEmpty) return MatchLevel.ready;
    if (missing.length <= 2) return MatchLevel.almost;
    return MatchLevel.needShopping;
  }

  /// Estimated cost of buying only the missing ingredients.
  double get costToBuy => missing.fold(0.0, (sum, i) => sum + i.estimatedPrice);

  bool isAvailable(RecipeIngredient i) => available.contains(i);
}
