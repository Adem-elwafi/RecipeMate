import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/core/data/mock_data.dart';
import 'package:recipemate/core/data/recipe_api.dart';
import 'package:recipemate/core/models/daily_nutrition.dart';
import 'package:recipemate/core/models/fridge_item.dart';
import 'package:recipemate/core/models/ingredient.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/models/recipe_completion.dart';
import 'package:recipemate/core/models/user_profile.dart';
import 'package:recipemate/core/providers/app_providers.dart';

void main() {
  tearDown(apiRecipeCache.clear);

  group('Unified Riverpod contracts (offline/fallback)', () {
    test(
      'pantryControllerProvider seeds MockData and supports CRUD + consume',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final initial = container.read(pantryItemsProvider);
        expect(initial.length, MockData.initialFridgeItems.length);

        final custom = FridgeItem(
          id: 'fi_test_custom',
          ingredient: const Ingredient(
            id: 'ing_test',
            name: 'Basilic',
            category: IngredientCategory.spices,
          ),
          quantity: 20,
          unit: 'g',
          expirationDate: DateTime.now().add(const Duration(days: 1)),
        );

        await container
            .read(pantryControllerProvider.notifier)
            .upsertItem(custom);
        expect(
          container
              .read(pantryItemsProvider)
              .any((i) => i.id == 'fi_test_custom'),
          isTrue,
        );
        expect(
          container
              .read(expiringSoonItemsProvider)
              .any((i) => i.id == 'fi_test_custom'),
          isTrue,
        );

        await container
            .read(pantryControllerProvider.notifier)
            .deleteItem('fi_test_custom');
        expect(
          container
              .read(pantryItemsProvider)
              .any((i) => i.id == 'fi_test_custom'),
          isFalse,
        );

        await container
            .read(pantryControllerProvider.notifier)
            .restoreItem(custom);
        expect(
          container
              .read(pantryItemsProvider)
              .any((i) => i.id == 'fi_test_custom'),
          isTrue,
        );

        final omelette = MockData.recipes.firstWhere((r) => r.id == 'rec_5');
        await container
            .read(pantryControllerProvider.notifier)
            .consumeForRecipe(omelette);

        final eggs = container
            .read(pantryItemsProvider)
            .firstWhere((i) => i.ingredient.id == 'ing_eggs');
        expect(eggs.quantity, 3);

        final nutrition = container.read(todayNutritionProvider);
        expect(nutrition.calories, omelette.calories * omelette.servings);
        expect(nutrition.completedRecipes, 1);

        final completions = container.read(recentCompletionsProvider);
        expect(completions, hasLength(1));
        expect(completions.first.recipeId, 'rec_5');
      },
    );

    test('favoriteIdsSetProvider and favoriteActionsProvider toggle locally when signed out', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(favoriteIdsSetProvider), isEmpty);

      await container.read(favoriteActionsProvider).toggleFavorite('rec_1');
      expect(container.read(favoriteIdsSetProvider), contains('rec_1'));

      await container
          .read(favoriteActionsProvider)
          .setFavorite('rec_1', isFavorite: false);
      expect(container.read(favoriteIdsSetProvider), isNot(contains('rec_1')));
    });

    test('allCatalogRecipesProvider & recipeByIdProvider merge sources with Firestore precedence', () async {
      apiRecipeCache['api_1'] = const Recipe(
        id: 'api_1',
        title: 'API Dish',
        description: 'From MealDB',
        imageUrl: '',
        prepTimeMinutes: 10,
        cookTimeMinutes: 15,
        calories: 300,
        proteinGrams: 10,
        carbsGrams: 40,
        fatGrams: 8,
        ingredients: [],
        instructions: ['Cook'],
      );

      final overrideMock = MockData.recipes.first.copyWith(
        title: 'Firestore Override',
      );
      const userRecipe = Recipe(
        id: 'user_rec_1',
        title: 'Recette Perso',
        description: 'Maison',
        imageUrl: '',
        prepTimeMinutes: 5,
        cookTimeMinutes: 5,
        calories: 200,
        proteinGrams: 12,
        carbsGrams: 20,
        fatGrams: 6,
        ingredients: [],
        instructions: ['Serve'],
      );

      final container = ProviderContainer(
        overrides: [
          firebaseAvailableProvider.overrideWithValue(true),
          currentUidProvider.overrideWithValue('uid-1'),
          sharedRecipesProvider.overrideWith(
            (ref) => Stream<List<Recipe>>.value([overrideMock]),
          ),
          userRecipesProvider.overrideWith(
            (ref, uid) => Stream<List<Recipe>>.value([userRecipe]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(sharedRecipesProvider.future);
      await container.read(userRecipesProvider('uid-1').future);

      final catalog = container.read(allCatalogRecipesProvider);
      expect(catalog.any((r) => r.id == 'api_1'), isTrue);
      expect(catalog.any((r) => r.id == 'user_rec_1'), isTrue);
      expect(
        container.read(recipeByIdProvider(overrideMock.id))?.title,
        'Firestore Override',
      );
    });
  });

  group('Unified Riverpod contracts (Firestore-backed)', () {
    test('activeUserProfileProvider, todayNutritionProvider, recentCompletionsProvider read streams', () async {
      const profile = UserProfile(id: 'uid-1', name: 'Adem');
      final todayKey = DailyNutrition.dateKeyFor(DateTime.now());
      final nutrition = DailyNutrition(
        dateKey: todayKey,
        calories: 500,
        completedRecipes: 1,
      );
      final completion = RecipeCompletion(
        id: 'c1',
        recipeId: 'rec_1',
        recipeTitle: 'Salade',
        completedAt: DateTime(2026, 11, 30, 12),
        dateKey: todayKey,
      );

      final container = ProviderContainer(
        overrides: [
          firebaseAvailableProvider.overrideWithValue(true),
          currentUidProvider.overrideWithValue('uid-1'),
          userProfileProvider.overrideWith(
            (ref, uid) => Stream<UserProfile?>.value(profile),
          ),
          dailyNutritionStreamProvider.overrideWith(
            (ref, args) => Stream<DailyNutrition>.value(nutrition),
          ),
          recentCompletionsStreamProvider.overrideWith(
            (ref, uid) => Stream<List<RecipeCompletion>>.value([completion]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(userProfileProvider('uid-1').future);
      await container.read(
        dailyNutritionStreamProvider((uid: 'uid-1', dateKey: todayKey)).future,
      );
      await container.read(recentCompletionsStreamProvider('uid-1').future);

      expect(container.read(activeUserProfileProvider)?.name, 'Adem');
      expect(container.read(todayNutritionProvider).calories, 500);
      expect(container.read(recentCompletionsProvider), [completion]);
    });
  });
}
