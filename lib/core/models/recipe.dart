import 'package:flutter/foundation.dart';
import 'package:recipemate/core/models/ingredient.dart';
import 'package:recipemate/core/utils/allergy_labels.dart';
import 'package:recipemate/core/utils/recipe_keywords.dart';

/// Full recipe representation with nutritional data and instructions.
@immutable
class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.prepTimeMinutes,
    required this.cookTimeMinutes,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.ingredients,
    required this.instructions,
    this.dietBadges = const [],
    this.allergens = const [],
    this.category = '',
    this.difficulty = 'Facile',
    this.dietTags = const <String>[],
    this.fiberGrams = 0,
    this.servings = 2,
    this.rating = 4.8,
    this.matchPercentage,
    this.isFavorite = false,
    this.authorId = '',
    this.ingredientKeywords = const <String>[],
    this.isPublic = true,
  });

  factory Recipe.fromMap(String id, Map<String, dynamic> map) {
    final ingredients =
        (map['ingredients'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map((raw) {
              final item = Map<String, dynamic>.from(raw);
              final categoryName = item['category'] as String? ?? 'other';
              final category = IngredientCategory.values.firstWhere(
                (value) => value.name == categoryName,
                orElse: () => IngredientCategory.other,
              );
              final name = item['name'] as String? ?? '';
              final unit = item['unit'] as String? ?? 'g';
              final defaultUnit = item['defaultUnit'] as String? ?? unit;
              final ingredientId =
                  item['id'] as String? ??
                  item['ingredientId'] as String? ??
                  name;
              return RecipeIngredient(
                ingredient: Ingredient(
                  id: ingredientId,
                  name: name,
                  category: category,
                  defaultUnit: defaultUnit,
                  imageUrl: item['imageUrl'] as String?,
                ),
                quantity: (item['quantity'] as num?)?.toDouble() ?? 0,
                unit: unit,
                notes: item['notes'] as String?,
              );
            })
            .toList();

    final rawKeywords = map['ingredientKeywords'] as List<dynamic>?;
    final badges = (map['dietBadges'] as List<dynamic>? ?? const <dynamic>[])
        .map((dynamic value) => value.toString())
        .toList();
    final category =
        map['category'] as String? ?? (badges.isEmpty ? '' : badges.first);
    final rawDietTags = map['dietTags'] as List<dynamic>?;
    final dietTags = rawDietTags == null || rawDietTags.isEmpty
        ? badges.where((String tag) => tag != category).toList()
        : rawDietTags.map((dynamic value) => value.toString()).toList();

    return Recipe(
      id: id,
      authorId: map['authorId'] as String? ?? map['creatorId'] as String? ?? '',
      isPublic: map['isPublic'] as bool? ?? true,
      ingredientKeywords: rawKeywords == null || rawKeywords.isEmpty
          ? RecipeKeywords.fromNames(
              ingredients.map((item) => item.ingredient.name),
            )
          : rawKeywords.map((dynamic value) => value.toString()).toList(),
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      prepTimeMinutes: (map['prepTimeMinutes'] as num?)?.toInt() ?? 0,
      cookTimeMinutes: (map['cookTimeMinutes'] as num?)?.toInt() ?? 0,
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 0,
      fatGrams: (map['fatGrams'] as num?)?.toDouble() ?? 0,
      dietBadges: badges,
      category: category,
      difficulty: map['difficulty'] as String? ?? 'Facile',
      dietTags: dietTags,
      fiberGrams: (map['fiberGrams'] as num?)?.toDouble() ?? 0,
      allergens: AllergyLabels.correctAll(map['allergens'] as List<dynamic>?),
      ingredients: ingredients,
      instructions: (map['instructions'] as List<dynamic>? ?? const <dynamic>[])
          .map((dynamic value) => value.toString())
          .toList(),
      servings: (map['servings'] as num?)?.toInt() ?? 2,
      rating: (map['rating'] as num?)?.toDouble() ?? 4.8,
    );
  }

  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final int prepTimeMinutes;
  final int cookTimeMinutes;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;

  final List<String> dietBadges;
  final List<String> allergens;

  /// Recipe category.
  final String category;

  /// Difficulty: Facile, Moyen or Difficile.
  final String difficulty;

  /// Diet tags.
  final List<String> dietTags;

  /// Fiber per serving, in grams.
  final double fiberGrams;

  final List<RecipeIngredient> ingredients;
  final List<String> instructions;

  final int servings;
  final double rating;
  final double? matchPercentage;
  final bool isFavorite;

  /// Author UID in Firestore.
  final String authorId;

  /// Normalized ingredient keywords for fridge search.
  final List<String> ingredientKeywords;

  /// Whether the recipe is publicly visible.
  final bool isPublic;

  /// Total preparation and cooking duration in minutes.
  int get totalTimeMinutes => prepTimeMinutes + cookTimeMinutes;

  /// Formatted total time.
  String get formattedTotalTime {
    if (totalTimeMinutes < 60) {
      return '$totalTimeMinutes min';
    }

    final hours = totalTimeMinutes ~/ 60;
    final mins = totalTimeMinutes % 60;

    return mins == 0 ? '${hours}h' : '${hours}h ${mins}min';
  }

  Recipe copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    int? prepTimeMinutes,
    int? cookTimeMinutes,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    List<String>? dietBadges,
    List<String>? allergens,
    String? category,
    String? difficulty,
    List<String>? dietTags,
    double? fiberGrams,
    List<RecipeIngredient>? ingredients,
    List<String>? instructions,
    int? servings,
    double? rating,
    double? matchPercentage,
    bool? isFavorite,
    String? authorId,
    List<String>? ingredientKeywords,
    bool? isPublic,
  }) {
    return Recipe(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      cookTimeMinutes: cookTimeMinutes ?? this.cookTimeMinutes,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      dietBadges: dietBadges ?? this.dietBadges,
      allergens: allergens ?? this.allergens,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      dietTags: dietTags ?? this.dietTags,
      fiberGrams: fiberGrams ?? this.fiberGrams,
      ingredients: ingredients ?? this.ingredients,
      instructions: instructions ?? this.instructions,
      servings: servings ?? this.servings,
      rating: rating ?? this.rating,
      matchPercentage: matchPercentage ?? this.matchPercentage,
      isFavorite: isFavorite ?? this.isFavorite,
      authorId: authorId ?? this.authorId,
      ingredientKeywords: ingredientKeywords ?? this.ingredientKeywords,
      isPublic: isPublic ?? this.isPublic,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'authorId': authorId,
    'creatorId': authorId,
    'isPublic': isPublic,
    'title': title,
    'ingredientKeywords': ingredientKeywords,
    'description': description,
    'imageUrl': imageUrl,
    'prepTimeMinutes': prepTimeMinutes,
    'cookTimeMinutes': cookTimeMinutes,
    'calories': calories,
    'proteinGrams': proteinGrams,
    'carbsGrams': carbsGrams,
    'fatGrams': fatGrams,
    'dietBadges': dietBadges,
    'category': category,
    'difficulty': difficulty,
    'dietTags': dietTags,
    'fiberGrams': fiberGrams,
    'allergens': AllergyLabels.correctAll(allergens),
    'ingredients': ingredients
        .map(
          (item) => <String, Object?>{
            'id': item.ingredient.id,
            'name': item.ingredient.name,
            'category': item.ingredient.category.name,
            'defaultUnit': item.ingredient.defaultUnit,
            if (item.ingredient.imageUrl != null)
              'imageUrl': item.ingredient.imageUrl,
            'quantity': item.quantity,
            'unit': item.unit,
            'notes': item.notes,
          },
        )
        .toList(),
    'instructions': instructions,
    'servings': servings,
    'rating': rating,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Recipe && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
