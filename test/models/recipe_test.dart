import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/core/data/mock_data.dart';
import 'package:recipemate/core/models/ingredient.dart';
import 'package:recipemate/core/models/recipe.dart';

void main() {
  group('Recipe Model Tests', () {
    test('Calculates totalTimeMinutes correctly', () {
      const recipe = Recipe(
        id: 'rec_test',
        title: 'Test Recipe',
        description: 'Test description',
        imageUrl: 'https://example.com/image.jpg',
        prepTimeMinutes: 15,
        cookTimeMinutes: 25,
        calories: 350,
        proteinGrams: 20,
        carbsGrams: 30,
        fatGrams: 10,
        ingredients: [],
        instructions: ['Step 1'],
      );

      expect(recipe.totalTimeMinutes, equals(40));
      expect(recipe.formattedTotalTime, equals('40 min'));
    });

    test('Formats total time greater than 60 minutes properly', () {
      const recipe = Recipe(
        id: 'rec_test_long',
        title: 'Long Recipe',
        description: 'Long description',
        imageUrl: 'https://example.com/image.jpg',
        prepTimeMinutes: 30,
        cookTimeMinutes: 60,
        calories: 600,
        proteinGrams: 35,
        carbsGrams: 60,
        fatGrams: 22,
        ingredients: [],
        instructions: ['Step 1'],
      );

      expect(recipe.totalTimeMinutes, equals(90));
      expect(recipe.formattedTotalTime, equals('1h 30min'));
    });

    test('Recipe copyWith works as expected', () {
      final original = MockData.recipes.first;
      final updated = original.copyWith(
        title: 'Titre Modifié',
        isFavorite: false,
      );

      expect(updated.id, equals(original.id));
      expect(updated.title, equals('Titre Modifié'));
      expect(updated.isFavorite, isFalse);
      expect(updated.calories, equals(original.calories));
    });

    test('les métadonnées E11 (catégorie, difficulté, régimes, fibres)', () {
      const recipe = Recipe(
        id: 'rec_e11',
        title: 'Salade',
        description: 'Description',
        imageUrl: '',
        prepTimeMinutes: 10,
        cookTimeMinutes: 0,
        calories: 120,
        proteinGrams: 5,
        carbsGrams: 12,
        fatGrams: 3,
        fiberGrams: 4,
        category: 'Entrées',
        difficulty: 'Moyen',
        dietTags: <String>['Vegan', 'Sans gluten'],
        ingredients: [],
        instructions: ['Mélanger'],
      );

      expect(recipe.category, equals('Entrées'));
      expect(recipe.difficulty, equals('Moyen'));
      expect(recipe.dietTags, equals(<String>['Vegan', 'Sans gluten']));
      expect(recipe.fiberGrams, equals(4));

      final updated = recipe.copyWith(difficulty: 'Facile');
      expect(updated.difficulty, equals('Facile'));
      expect(updated.category, equals('Entrées'));
      expect(updated.fiberGrams, equals(4));
    });

    test('RecipeIngredient displayText format', () {
      const ingredient = Ingredient(
        id: 'ing_oil',
        name: "Huile d'olive",
        category: IngredientCategory.spices,
      );

      const ri1 = RecipeIngredient(
        ingredient: ingredient,
        quantity: 2,
        unit: 'c. à soupe',
      );
      expect(ri1.displayText, equals("2 c. à soupe Huile d'olive"));

      const ri2 = RecipeIngredient(
        ingredient: ingredient,
        quantity: 1,
        unit: '',
      );
      expect(ri2.displayText, equals("1 Huile d'olive"));
    });

    test('toMap and fromMap preserve metadata, structured ingredients, and creatorId', () {
      const recipe = Recipe(
        id: 'rec_custom',
        title: 'Curry vert',
        description: 'Crémeux et parfumé',
        imageUrl: 'https://example.com/curry.jpg',
        prepTimeMinutes: 15,
        cookTimeMinutes: 20,
        calories: 480,
        proteinGrams: 18,
        carbsGrams: 42,
        fatGrams: 22,
        fiberGrams: 6.5,
        category: 'Plats',
        difficulty: 'Moyen',
        dietTags: <String>['Vegan', 'Sans gluten'],
        dietBadges: <String>['Plats', 'Vegan'],
        allergens: <String>['Guten', 'Soja'],
        authorId: 'uid-author',
        isPublic: false,
        ingredientKeywords: <String>['pois chiches', 'lait de coco'],
        ingredients: <RecipeIngredient>[
          RecipeIngredient(
            ingredient: Ingredient(
              id: 'ing_chickpeas',
              name: 'Pois chiches',
              category: IngredientCategory.grains,
              defaultUnit: 'g',
            ),
            quantity: 200,
            unit: 'g',
            notes: 'Égouttés',
          ),
        ],
        instructions: <String>['Mijoter 20 min'],
        servings: 4,
        rating: 4.9,
      );

      final map = recipe.toMap();
      expect(map['authorId'], 'uid-author');
      expect(map['creatorId'], 'uid-author');
      expect(map['isPublic'], isFalse);
      expect(map['allergens'], <String>['Gluten', 'Soja']);

      final parsed = Recipe.fromMap(
        'rec_custom',
        Map<String, dynamic>.from(map),
      );
      expect(parsed.id, 'rec_custom');
      expect(parsed.authorId, 'uid-author');
      expect(parsed.isPublic, isFalse);
      expect(parsed.difficulty, 'Moyen');
      expect(parsed.category, 'Plats');
      expect(parsed.dietTags, <String>['Vegan', 'Sans gluten']);
      expect(parsed.allergens, <String>['Gluten', 'Soja']);
      expect(parsed.fiberGrams, 6.5);
      expect(parsed.ingredients, hasLength(1));
      expect(parsed.ingredients.first.ingredient.id, 'ing_chickpeas');
      expect(parsed.ingredients.first.notes, 'Égouttés');
    });

    test(
      'fromMap falls back to creatorId and legacy ingredient without id',
      () {
        final parsed = Recipe.fromMap('rec_legacy', const <String, dynamic>{
          'creatorId': 'uid-legacy',
          'title': 'Soupe',
          'dietBadges': <String>['Soupes', 'Végétarien'],
          'ingredients': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Carottes',
              'category': 'vegetables',
              'quantity': 3,
              'unit': 'pièce',
            },
          ],
        });

        expect(parsed.authorId, 'uid-legacy');
        expect(parsed.isPublic, isTrue);
        expect(parsed.category, 'Soupes');
        expect(parsed.dietTags, <String>['Végétarien']);
        expect(parsed.ingredients.first.ingredient.id, 'Carottes');
        expect(parsed.ingredientKeywords, contains('carottes'));
      },
    );
  });
}
