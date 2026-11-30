import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/core/models/recipe_completion.dart';

void main() {
  group('RecipeCompletion', () {
    test('copyWith only overrides given values', () {
      final completion = RecipeCompletion(
        recipeId: 'rec_1',
        recipeTitle: 'Salade grecque au poulet',
        completedAt: DateTime(2026, 11, 16, 10, 30),
      );
      final updated = completion.copyWith(recipeId: 'rec_5');
      expect(updated.recipeId, 'rec_5');
      expect(updated.recipeTitle, 'Salade grecque au poulet');
      expect(updated.completedAt, completion.completedAt);
    });

    test('value equality', () {
      final at = DateTime(2026, 11, 16, 10, 30);
      final a = RecipeCompletion(
        recipeId: 'rec_1',
        recipeTitle: 'T',
        completedAt: at,
      );
      final b = RecipeCompletion(
        recipeId: 'rec_1',
        recipeTitle: 'T',
        completedAt: at,
      );
      final c = RecipeCompletion(
        recipeId: 'rec_2',
        recipeTitle: 'T',
        completedAt: at,
      );
      expect(a, b);
      expect(a == c, isFalse);
    });

    test('toMap and fromMap round-trip with Timestamp and ISO string', () {
      final at = DateTime(2026, 11, 30, 12, 30);
      final completion = RecipeCompletion(
        id: 'comp_1',
        recipeId: 'rec_1',
        recipeTitle: 'Bol Buddha',
        completedAt: at,
        servings: 2,
        calories: 920,
        proteinGrams: 48,
        carbsGrams: 84,
        fatGrams: 30,
        dateKey: '2026-11-30',
      );

      final map = completion.toMap();
      expect(map['completedAt'], isA<Timestamp>());

      final fromTs = RecipeCompletion.fromMap(
        'comp_1',
        Map<String, dynamic>.from(map),
      );
      expect(fromTs, completion);

      final fromIso = RecipeCompletion.fromMap('comp_2', <String, dynamic>{
        'recipeId': 'rec_1',
        'recipeTitle': 'Bol Buddha',
        'completedAt': at.toIso8601String(),
        'servings': 3,
      });
      expect(fromIso.id, 'comp_2');
      expect(fromIso.completedAt, at);
      expect(fromIso.servings, 3);
    });
  });
}
