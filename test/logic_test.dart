import 'package:flutter_test/flutter_test.dart';
import 'package:pantrypal/logic/expiry_helper.dart';
import 'package:pantrypal/logic/name_normalizer.dart';
import 'package:pantrypal/logic/recipe_matcher.dart';
import 'package:pantrypal/logic/substitution_engine.dart';
import 'package:pantrypal/logic/unit_converter.dart';
import 'package:pantrypal/models/ingredient.dart';
import 'package:pantrypal/models/recipe.dart';
import 'package:pantrypal/models/recipe_match.dart';
import 'package:pantrypal/models/substitution.dart';

Ingredient pantryItem(String name, {double qty = 1, String unit = 'pcs', int daysLeft = 5}) {
  final now = DateTime.now();
  return Ingredient(
    id: name,
    name: name,
    normalizedName: NameNormalizer.normalize(name),
    category: 'Other',
    quantity: qty,
    unit: unit,
    storageLocation: 'Fridge',
    expiryDate: DateTime(now.year, now.month, now.day + daysLeft),
    createdAt: now,
    updatedAt: now,
  );
}

Recipe recipe(List<RecipeIngredient> ingredients, {List<String> tags = const []}) => Recipe(
      id: 'r1',
      name: 'Test',
      description: '',
      category: 'Dinner',
      cuisine: 'Test',
      difficulty: 'Easy',
      prepMinutes: 5,
      cookMinutes: 5,
      servings: 2,
      emoji: '🍲',
      tags: tags,
      ingredients: ingredients,
      steps: const [],
    );

RecipeIngredient ri(String name, double qty, String unit, {bool optional = false}) =>
    RecipeIngredient(
      name: name,
      normalizedName: NameNormalizer.normalize(name),
      quantity: qty,
      unit: unit,
      optional: optional,
    );

void main() {
  group('NameNormalizer', () {
    test('singularises and lowercases', () {
      expect(NameNormalizer.normalize('Tomatoes'), 'tomato');
      expect(NameNormalizer.normalize('  EGGS '), 'egg');
      expect(NameNormalizer.normalize('Green Chillies'), 'green chili');
    });
    test('applies aliases including Urdu names', () {
      expect(NameNormalizer.normalize('Dahi'), 'yogurt');
      expect(NameNormalizer.normalize('Atta'), 'wheat flour');
      expect(NameNormalizer.normalize('Spring onions'), 'green onion');
    });
    test('specific pantry names cover general recipe names', () {
      expect(NameNormalizer.matches('basmati rice', 'rice'), isTrue);
      expect(NameNormalizer.matches('coriander powder', 'coriander'), isFalse);
    });
  });

  group('UnitConverter', () {
    test('converts within a family', () {
      expect(UnitConverter.convert(1, 'kg', 'g'), 1000);
      expect(UnitConverter.convert(2, 'cup', 'ml'), 480);
    });
    test('returns null across families', () {
      expect(UnitConverter.convert(1, 'kg', 'pcs'), isNull);
    });
    test('formats numbers nicely', () {
      expect(UnitConverter.format(2), '2');
      expect(UnitConverter.format(1.5), '1.5');
      expect(UnitConverter.format(0.25), '0.25');
    });
  });

  group('ExpiryHelper', () {
    final today = DateTime.now();
    test('detects status', () {
      expect(ExpiryHelper.statusFor(today.subtract(const Duration(days: 2)), 3), ExpiryStatus.expired);
      expect(ExpiryHelper.statusFor(today.add(const Duration(days: 2)), 3), ExpiryStatus.expiringSoon);
      expect(ExpiryHelper.statusFor(today.add(const Duration(days: 10)), 3), ExpiryStatus.fresh);
    });
  });

  group('RecipeMatcher', () {
    final r = recipe([
      ri('Rice', 2, 'cup'),
      ri('Onion', 1, 'pcs'),
      ri('Salt', 1, 'tsp'),
      ri('Coriander', 1, 'tbsp', optional: true),
    ]);

    test('ready when everything is available (staples assumed)', () {
      final m = RecipeMatcher.match(r, [pantryItem('Basmati rice'), pantryItem('Onions')], {'salt'});
      expect(m.level, MatchLevel.ready);
      expect(m.missing, isEmpty);
    });

    test('optional ingredients never count as missing', () {
      final m = RecipeMatcher.match(r, [pantryItem('Rice'), pantryItem('Onion')], {'salt'});
      expect(m.missing.map((i) => i.normalizedName), isNot(contains('coriander')));
    });

    test('expired items are not available', () {
      final m = RecipeMatcher.match(
          r, [pantryItem('Rice', daysLeft: -1), pantryItem('Onion')], {'salt'});
      expect(m.missing.map((i) => i.normalizedName), contains('rice'));
      expect(m.level, MatchLevel.almost);
    });

    test('flags low quantity when units are comparable', () {
      final big = recipe([ri('Chicken', 1, 'kg')]);
      final m = RecipeMatcher.match(big, [pantryItem('Chicken', qty: 500, unit: 'g')], {});
      expect(m.lowQuantity, hasLength(1));
    });
  });

  group('SubstitutionEngine', () {
    const rules = [
      SubstitutionRule(
        from: 'lemon',
        to: 'vinegar',
        toDisplay: 'Vinegar',
        ratio: 'half',
        note: '',
        notFor: ['dessert'],
      ),
    ];
    const engine = SubstitutionEngine(rules);

    test('suggests a suitable swap', () {
      final s = engine.suggest('lemon', recipe([], tags: ['curry']), [pantryItem('Vinegar')]);
      expect(s, hasLength(1));
      expect(s.first.inPantry, isTrue);
    });

    test('hides unsuitable swaps', () {
      final s = engine.suggest('lemon', recipe([], tags: ['dessert']), []);
      expect(s, isEmpty);
    });
  });
}
