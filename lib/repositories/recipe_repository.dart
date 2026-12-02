import '../models/recipe.dart';
import '../models/substitution.dart';
import 'recipe_sources/recipe_data_source.dart';

/// Screens talk to this repository, never to a data source directly.
class RecipeRepository {
  RecipeRepository(this._source);

  final RecipeDataSource _source;

  Future<List<Recipe>> getRecipes() => _source.fetchRecipes();
  Future<List<SubstitutionRule>> getSubstitutions() => _source.fetchSubstitutions();
}
