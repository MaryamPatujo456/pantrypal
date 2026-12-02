import '../models/ingredient.dart';
import '../models/recipe.dart';
import '../models/substitution.dart';
import 'name_normalizer.dart';

/// Suggests suitable replacements for a missing ingredient.
/// Rules carry conditions so unsuitable swaps are filtered out
/// (e.g. no vinegar-for-lemon in desserts or drinks).
class SubstitutionEngine {
  const SubstitutionEngine(this.rules);

  final List<SubstitutionRule> rules;

  List<SubstitutionSuggestion> suggest(
    String normalizedName,
    Recipe recipe,
    List<Ingredient> pantry,
  ) {
    final usable = pantry.where((i) => i.isActive && !i.isExpired);
    final suggestions = rules
        .where((r) => r.from == normalizedName && r.appliesTo(recipe))
        .map((r) => SubstitutionSuggestion(
              rule: r,
              inPantry: usable.any((p) => NameNormalizer.matches(p.normalizedName, r.to)),
            ))
        .toList();
    // Show the ones the user can make right now first.
    suggestions.sort((a, b) => (b.inPantry ? 1 : 0).compareTo(a.inPantry ? 1 : 0));
    return suggestions;
  }

  bool hasRulesFor(String normalizedName, Recipe recipe) =>
      rules.any((r) => r.from == normalizedName && r.appliesTo(recipe));
}
