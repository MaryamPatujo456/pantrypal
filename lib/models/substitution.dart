import '../logic/name_normalizer.dart';
import 'recipe.dart';

/// "Use X instead of Y" rule, with conditions about which recipes it suits.
class SubstitutionRule {
  const SubstitutionRule({
    required this.from,
    required this.to,
    required this.toDisplay,
    required this.ratio,
    required this.note,
    this.onlyFor = const [],
    this.notFor = const [],
  });

  final String from; // normalized
  final String to; // normalized (what to look for in the pantry)
  final String toDisplay;
  final String ratio;
  final String note;
  final List<String> onlyFor; // recipe tags this rule is limited to
  final List<String> notFor; // recipe tags where this rule is unsuitable

  bool appliesTo(Recipe recipe) {
    if (notFor.any(recipe.tags.contains)) return false;
    if (onlyFor.isNotEmpty && !onlyFor.any(recipe.tags.contains)) return false;
    return true;
  }

  factory SubstitutionRule.fromJson(Map<String, dynamic> json) => SubstitutionRule(
        from: NameNormalizer.normalize(json['from'] as String),
        to: NameNormalizer.normalize(json['to'] as String),
        toDisplay: (json['display'] as String?) ?? json['to'] as String,
        ratio: json['ratio'] as String,
        note: json['note'] as String,
        onlyFor: ((json['onlyFor'] as List?) ?? const []).map((e) => e.toString()).toList(),
        notFor: ((json['notFor'] as List?) ?? const []).map((e) => e.toString()).toList(),
      );
}

class SubstitutionSuggestion {
  const SubstitutionSuggestion({required this.rule, required this.inPantry});

  final SubstitutionRule rule;
  final bool inPantry;
}
