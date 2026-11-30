import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/core/data/recipe_database.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/features/cooking_mode/controllers/cooking_controller.dart';
import 'package:recipemate/features/cooking_mode/cooking_mode_screen.dart';

void main() {
  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
  });

  tearDownAll(() {
    HttpOverrides.global = null;
  });

  testWidgets(
    'finishing the cooking flow deducts ingredients from the fridge',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            firebaseAvailableProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(home: CookingModeScreen(recipeId: 'rec_5')),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(CookingModeScreen)),
      );

      // Fridge starts with 6 eggs; the omelette needs 3.
      expect(
        container
            .read(recipeDatabaseProvider.notifier)
            .fridgeItem('ing_eggs')
            ?.quantity,
        6,
      );
      expect(
        container
            .read(pantryItemsProvider)
            .firstWhere((item) => item.ingredient.id == 'ing_eggs')
            .quantity,
        6,
      );

      final controller = container.read(
        cookingControllerProvider('rec_5').notifier,
      );
      while (!container.read(cookingControllerProvider('rec_5')).isCompleted) {
        controller.nextStep();
      }
      await tester.pumpAndSettle();

      final db = container.read(recipeDatabaseProvider.notifier);
      expect(db.fridgeItem('ing_eggs')?.quantity, 3);
      expect(container.read(recipeDatabaseProvider).today.completedRecipes, 1);
      expect(db.recipeCompletionCount('rec_5'), 1);

      expect(
        container
            .read(pantryItemsProvider)
            .firstWhere((item) => item.ingredient.id == 'ing_eggs')
            .quantity,
        3,
      );
      expect(container.read(todayNutritionProvider).completedRecipes, 1);
      expect(container.read(recentCompletionsProvider).length, 1);
      expect(container.read(recentCompletionsProvider).first.recipeId, 'rec_5');
    },
  );

  testWidgets(
    'renders empty instructions guard without crashing when recipe has no steps',
    (tester) async {
      const emptyStepsRecipe = Recipe(
        id: 'empty_steps_rec',
        title: 'Salade minute',
        description: 'Sans étapes détaillées',
        imageUrl: '',
        prepTimeMinutes: 5,
        cookTimeMinutes: 0,
        calories: 180,
        proteinGrams: 6,
        carbsGrams: 14,
        fatGrams: 9,
        ingredients: [],
        instructions: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            firebaseAvailableProvider.overrideWithValue(false),
            recipeByIdProvider('empty_steps_rec')
                .overrideWithValue(emptyStepsRecipe),
          ],
          child: const MaterialApp(
            home: CookingModeScreen(recipeId: 'empty_steps_rec'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Aucune étape disponible'), findsOneWidget);
      expect(
        find.text(
          'Cette recette ne contient pas encore d’étapes de préparation.',
        ),
        findsOneWidget,
      );
      expect(find.text('Retour à la recette'), findsOneWidget);
    },
  );

  testWidgets('renders missing recipe guard when recipeId is unknown', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          firebaseAvailableProvider.overrideWithValue(false),
        ],
        child: const MaterialApp(
          home: CookingModeScreen(recipeId: 'unknown_recipe_id'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Recette introuvable'), findsOneWidget);
    expect(find.text('Cette recette n’est plus disponible.'), findsOneWidget);
  });
}

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _transparentPng.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_transparentPng).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const List<int> _transparentPng = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];
