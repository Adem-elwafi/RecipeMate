import 'package:flutter/foundation.dart';

/// Aggregated nutrition totals of the day.
///
/// Updated as the user finishes recipes; displayed on the home dashboard
/// and persisted through the database so the values survive a restart.
@immutable
class DailyNutrition {
  const DailyNutrition({
    this.dateKey = '',
    this.calories = 0,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    this.fiberGrams = 0,
    this.completedRecipes = 0,
  });

  factory DailyNutrition.fromMap(Map<String, dynamic> map) {
    return DailyNutrition(
      dateKey: map['dateKey'] as String? ?? '',
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 0,
      fatGrams: (map['fatGrams'] as num?)?.toDouble() ?? 0,
      fiberGrams: (map['fiberGrams'] as num?)?.toDouble() ?? 0,
      completedRecipes: (map['completedRecipes'] as num?)?.toInt() ?? 0,
    );
  }

  /// Canonical Firestore document ID (`YYYY-MM-DD`) for [date].
  static String dateKeyFor(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  final String dateKey;
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double fiberGrams;
  final int completedRecipes;

  DailyNutrition copyWith({
    String? dateKey,
    double? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    double? fiberGrams,
    int? completedRecipes,
  }) {
    return DailyNutrition(
      dateKey: dateKey ?? this.dateKey,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      fiberGrams: fiberGrams ?? this.fiberGrams,
      completedRecipes: completedRecipes ?? this.completedRecipes,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'dateKey': dateKey,
    'calories': calories,
    'proteinGrams': proteinGrams,
    'carbsGrams': carbsGrams,
    'fatGrams': fatGrams,
    'fiberGrams': fiberGrams,
    'completedRecipes': completedRecipes,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyNutrition &&
          runtimeType == other.runtimeType &&
          dateKey == other.dateKey &&
          calories == other.calories &&
          proteinGrams == other.proteinGrams &&
          carbsGrams == other.carbsGrams &&
          fatGrams == other.fatGrams &&
          fiberGrams == other.fiberGrams &&
          completedRecipes == other.completedRecipes;

  @override
  int get hashCode => Object.hash(
    dateKey,
    calories,
    proteinGrams,
    carbsGrams,
    fatGrams,
    fiberGrams,
    completedRecipes,
  );
}
