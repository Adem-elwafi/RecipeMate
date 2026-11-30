import 'package:recipemate/core/models/fridge_item.dart';
import 'package:recipemate/core/models/ingredient.dart';
import 'package:recipemate/core/utils/recipe_keywords.dart';

/// Shared ingredient normalization and matching helpers across fridge, recipes,
/// and Firestore pantry deductions.
abstract final class IngredientMatcher {
  /// Normalizes [raw] using [RecipeKeywords.normalize] (lowercase, accent
  /// folding, collapsed whitespace).
  static String normalizeName(String raw) => RecipeKeywords.normalize(raw);

  /// Reduces French plural tokens (trailing `s`/`x` for words > 3 chars) to
  /// their singular root.
  static String singularize(String normalized) {
    final words = normalized
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map((word) {
          if (word.length > 3 && (word.endsWith('s') || word.endsWith('x'))) {
            return word.substring(0, word.length - 1);
          }
          return word;
        });
    return words.join(' ');
  }

  /// Returns `true` if [a] and [b] represent the same ingredient by exact `id`
  /// or by normalized / singularized name match.
  static bool matches(Ingredient a, Ingredient b) {
    if (a.id.isNotEmpty && a.id == b.id) {
      return true;
    }

    final nameA = normalizeName(a.name);
    final nameB = normalizeName(b.name);
    if (nameA.isEmpty || nameB.isEmpty) {
      return false;
    }

    if (nameA == nameB || nameA.contains(nameB) || nameB.contains(nameA)) {
      return true;
    }

    final rootA = singularize(nameA);
    final rootB = singularize(nameB);
    if (rootA.length >= 3 && rootB.length >= 3) {
      return rootA == rootB || rootA.contains(rootB) || rootB.contains(rootA);
    }

    return false;
  }

  /// Finds the best matching [FridgeItem] in [pantry] for [needed], preferring
  /// an exact ingredient ID match before falling back to name matching.
  static FridgeItem? findMatchingFridgeItem(
    RecipeIngredient needed,
    List<FridgeItem> pantry,
  ) {
    for (final item in pantry) {
      if (item.ingredient.id.isNotEmpty &&
          item.ingredient.id == needed.ingredient.id) {
        return item;
      }
    }
    for (final item in pantry) {
      if (matches(item.ingredient, needed.ingredient)) {
        return item;
      }
    }
    return null;
  }

  /// Returns `true` if [needed] is present in [pantry] with positive quantity.
  static bool isAvailable(RecipeIngredient needed, List<FridgeItem> pantry) {
    final matched = findMatchingFridgeItem(needed, pantry);
    return matched != null && matched.quantity > 0;
  }
}
