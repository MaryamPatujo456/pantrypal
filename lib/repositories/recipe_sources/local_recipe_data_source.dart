import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../models/recipe.dart';
import '../../models/substitution.dart';
import 'recipe_data_source.dart';

/// Reads the bundled demonstration dataset from assets/data/.
class LocalRecipeDataSource implements RecipeDataSource {
  @override
  Future<List<Recipe>> fetchRecipes() async {
    final raw = await rootBundle.loadString('assets/data/recipes.json');
    final list = jsonDecode(raw) as List;
    return list.map((e) => Recipe.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<SubstitutionRule>> fetchSubstitutions() async {
    final raw = await rootBundle.loadString('assets/data/substitutions.json');
    final list = jsonDecode(raw) as List;
    return list.map((e) => SubstitutionRule.fromJson(e as Map<String, dynamic>)).toList();
  }
}
