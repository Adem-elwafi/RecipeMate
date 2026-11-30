import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/core/models/fridge_item.dart';
import 'package:recipemate/core/models/ingredient.dart';
import 'package:recipemate/core/utils/ingredient_matcher.dart';

void main() {
  group('IngredientMatcher', () {
    test('normalizeName folds accents, case, ligatures, and whitespace', () {
      expect(
        IngredientMatcher.normalizeName('  Épinards  FRAIS '),
        'epinards frais',
      );
      expect(IngredientMatcher.normalizeName('Œufs Bio'), 'oeufs bio');
    });

    test('matches by exact id, accent-folded name, and French plurals', () {
      const a = Ingredient(
        id: 'ing_eggs',
        name: 'Œufs frais bio',
        category: IngredientCategory.dairy,
      );
      const sameId = Ingredient(
        id: 'ing_eggs',
        name: 'Eggs',
        category: IngredientCategory.dairy,
      );
      const pluralDiffId = Ingredient(
        id: 'other_id',
        name: 'oeuf',
        category: IngredientCategory.dairy,
      );
      const unrelated = Ingredient(
        id: 'ing_sugar',
        name: 'Sucre',
        category: IngredientCategory.other,
      );

      expect(IngredientMatcher.matches(a, sameId), isTrue);
      expect(IngredientMatcher.matches(a, pluralDiffId), isTrue);
      expect(IngredientMatcher.matches(a, unrelated), isFalse);
    });

    test('findMatchingFridgeItem prefers exact ID match over name match', () {
      final now = DateTime(2026, 12, 1);
      final byName = FridgeItem(
        id: 'fi_name',
        ingredient: const Ingredient(
          id: 'custom_1',
          name: 'Tomates',
          category: IngredientCategory.vegetables,
        ),
        quantity: 2,
        unit: 'pièce',
        expirationDate: now,
      );
      final byId = FridgeItem(
        id: 'fi_id',
        ingredient: const Ingredient(
          id: 'ing_cherry_tomatoes',
          name: 'Tomates cerises',
          category: IngredientCategory.vegetables,
        ),
        quantity: 250,
        unit: 'g',
        expirationDate: now,
      );

      const needed = RecipeIngredient(
        ingredient: Ingredient(
          id: 'ing_cherry_tomatoes',
          name: 'Tomates cerises',
          category: IngredientCategory.vegetables,
        ),
        quantity: 100,
        unit: 'g',
      );

      final found = IngredientMatcher.findMatchingFridgeItem(needed, [
        byName,
        byId,
      ]);
      expect(found?.id, 'fi_id');
      expect(IngredientMatcher.isAvailable(needed, [byName, byId]), isTrue);
      expect(
        IngredientMatcher.isAvailable(needed, [byId.copyWith(quantity: 0)]),
        isFalse,
      );
    });
  });
}
