import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// One finished recipe: the recipe and when it was finished.
///
/// Records are kept in the database. Recipes finished by many people
/// show up in the home screen's popular section.
@immutable
class RecipeCompletion {
  const RecipeCompletion({
    required this.recipeId,
    required this.recipeTitle,
    required this.completedAt,
    this.id = '',
    this.servings = 1,
    this.calories = 0,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    this.dateKey = '',
  });

  factory RecipeCompletion.fromMap(String id, Map<String, dynamic> map) {
    final rawCompletedAt = map['completedAt'];
    DateTime? completedAt;
    if (rawCompletedAt is Timestamp) {
      completedAt = rawCompletedAt.toDate();
    } else if (rawCompletedAt is String) {
      completedAt = DateTime.tryParse(rawCompletedAt);
    }

    return RecipeCompletion(
      id: id,
      recipeId: map['recipeId'] as String? ?? '',
      recipeTitle: map['recipeTitle'] as String? ?? '',
      completedAt: completedAt ?? DateTime.now(),
      servings: (map['servings'] as num?)?.toInt() ?? 1,
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 0,
      fatGrams: (map['fatGrams'] as num?)?.toDouble() ?? 0,
      dateKey: map['dateKey'] as String? ?? '',
    );
  }

  final String id;
  final String recipeId;
  final String recipeTitle;
  final DateTime completedAt;
  final int servings;
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final String dateKey;

  RecipeCompletion copyWith({
    String? id,
    String? recipeId,
    String? recipeTitle,
    DateTime? completedAt,
    int? servings,
    double? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    String? dateKey,
  }) {
    return RecipeCompletion(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      recipeTitle: recipeTitle ?? this.recipeTitle,
      completedAt: completedAt ?? this.completedAt,
      servings: servings ?? this.servings,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      dateKey: dateKey ?? this.dateKey,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'recipeId': recipeId,
    'recipeTitle': recipeTitle,
    'completedAt': Timestamp.fromDate(completedAt),
    'servings': servings,
    'calories': calories,
    'proteinGrams': proteinGrams,
    'carbsGrams': carbsGrams,
    'fatGrams': fatGrams,
    'dateKey': dateKey,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecipeCompletion &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          recipeId == other.recipeId &&
          recipeTitle == other.recipeTitle &&
          completedAt == other.completedAt &&
          servings == other.servings &&
          calories == other.calories &&
          proteinGrams == other.proteinGrams &&
          carbsGrams == other.carbsGrams &&
          fatGrams == other.fatGrams &&
          dateKey == other.dateKey;

  @override
  int get hashCode => Object.hash(
    id,
    recipeId,
    recipeTitle,
    completedAt,
    servings,
    calories,
    proteinGrams,
    carbsGrams,
    fatGrams,
    dateKey,
  );
}
