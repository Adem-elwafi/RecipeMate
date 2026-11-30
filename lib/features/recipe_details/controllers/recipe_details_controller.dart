import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/utils/ingredient_matcher.dart';

/// State of a recipe detail sheet: servings, checked ingredients and favorite.
class RecipeDetailsState {
  const RecipeDetailsState({
    required this.servings,
    required this.checkedIngredientIds,
    this.isFavorite = false,
  });

  final int servings;
  final Set<String> checkedIngredientIds;
  final bool isFavorite;

  RecipeDetailsState copyWith({
    int? servings,
    Set<String>? checkedIngredientIds,
    bool? isFavorite,
  }) => RecipeDetailsState(
    servings: servings ?? this.servings,
    checkedIngredientIds: checkedIngredientIds ?? this.checkedIngredientIds,
    isFavorite: isFavorite ?? this.isFavorite,
  );
}

/// Per-recipe controller created on demand for each detail screen.
class RecipeDetailsController
    extends FamilyNotifier<RecipeDetailsState, String> {
  @override
  RecipeDetailsState build(String recipeId) {
    final pantryItems = ref.watch(pantryItemsProvider);
    final recipe = ref.watch(recipeByIdProvider(recipeId));
    if (recipe == null) {
      return const RecipeDetailsState(
        servings: 2,
        checkedIngredientIds: <String>{},
      );
    }
    return RecipeDetailsState(
      servings: recipe.servings,
      checkedIngredientIds: recipe.ingredients
          .where((item) => IngredientMatcher.isAvailable(item, pantryItems))
          .map((item) => item.ingredient.id)
          .toSet(),
      isFavorite: recipe.isFavorite,
    );
  }

  void changeServings(int delta) {
    final next = state.servings + delta;
    if (next < 1 || next > 12) return;
    state = state.copyWith(servings: next);
  }

  void toggleIngredient(String ingredientId) {
    final checked = Set<String>.from(state.checkedIngredientIds);
    if (!checked.remove(ingredientId)) {
      checked.add(ingredientId);
    }
    state = state.copyWith(checkedIngredientIds: checked);
  }

  void toggleFavorite() =>
      state = state.copyWith(isFavorite: !state.isFavorite);
}

final recipeDetailsControllerProvider =
    NotifierProvider.family<
      RecipeDetailsController,
      RecipeDetailsState,
      String
    >(RecipeDetailsController.new);
