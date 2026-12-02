import '../../models/recipe.dart';
import '../../models/substitution.dart';

/// The contract every recipe source must follow. Today the app uses
/// LocalRecipeDataSource; an online API source can implement this later
/// without changing any screen.
abstract class RecipeDataSource {
  Future<List<Recipe>> fetchRecipes();
  Future<List<SubstitutionRule>> fetchSubstitutions();
}
