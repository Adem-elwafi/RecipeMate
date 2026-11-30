import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/core/data/mock_data.dart';
import 'package:recipemate/core/models/fridge_item.dart';
import 'package:recipemate/core/models/ingredient.dart';

void main() {
  group('FridgeItem Model Tests', () {
    test('Calculates isExpiringSoon true when expiring within 3 days', () {
      final now = DateTime.now();
      final item = FridgeItem(
        id: 'fi_soon',
        ingredient: MockData.ingFeta,
        quantity: 150,
        unit: 'g',
        expirationDate: now.add(const Duration(days: 2)),
      );

      expect(item.daysUntilExpiration, equals(2));
      expect(item.isExpiringSoon, isTrue);
      expect(item.isExpired, isFalse);
      expect(item.expirationLabel, equals('Expire dans 2 jours'));
    });

    test('Correctly identifies expired items', () {
      final now = DateTime.now();
      final item = FridgeItem(
        id: 'fi_expired',
        ingredient: MockData.ingSpinach,
        quantity: 100,
        unit: 'g',
        expirationDate: now.subtract(const Duration(days: 1)),
      );

      expect(item.isExpired, isTrue);
      expect(item.isExpiringSoon, isFalse);
      expect(item.expirationLabel, equals('Périmé depuis hier'));
    });

    test('Identifies items expiring today', () {
      final now = DateTime.now();
      final item = FridgeItem(
        id: 'fi_today',
        ingredient: MockData.ingCherryTomatoes,
        quantity: 200,
        unit: 'g',
        expirationDate: DateTime(now.year, now.month, now.day),
      );

      expect(item.daysUntilExpiration, equals(0));
      expect(item.isExpiringSoon, isTrue);
      expect(item.expirationLabel, equals("Expire aujourd'hui"));
    });

    test('FridgeItem copyWith updates fields cleanly', () {
      final original = MockData.initialFridgeItems.first;
      final updated = original.copyWith(quantity: 500, unit: 'kg');

      expect(updated.id, equals(original.id));
      expect(updated.quantity, equals(500));
      expect(updated.unit, equals('kg'));
      expect(updated.ingredient, equals(original.ingredient));
    });

    test('toMap and fromMap round-trip with Timestamp and barcode', () {
      final expiry = DateTime(2026, 12, 10);
      final added = DateTime(2026, 11, 30);
      final item = FridgeItem(
        id: 'fi_epinards',
        ingredient: const Ingredient(
          id: 'ing_spinach',
          name: 'Épinards frais',
          category: IngredientCategory.vegetables,
          defaultUnit: 'g',
          imageUrl: 'https://example.com/spinach.jpg',
        ),
        quantity: 200,
        unit: 'g',
        expirationDate: expiry,
        addedDate: added,
        barcode: '3760123456789',
      );

      final map = item.toMap();
      expect(map['ingredientId'], 'ing_spinach');
      expect(map['normalizedName'], 'epinards frais');
      expect(map['category'], 'vegetables');
      expect(map['barcode'], '3760123456789');
      expect(map['expirationDate'], isA<Timestamp>());
      expect(map['addedDate'], isA<Timestamp>());

      final parsed = FridgeItem.fromMap(
        'fi_epinards',
        Map<String, dynamic>.from(map),
      );
      expect(parsed.id, 'fi_epinards');
      expect(parsed.ingredient.id, 'ing_spinach');
      expect(parsed.ingredient.name, 'Épinards frais');
      expect(parsed.ingredient.category, IngredientCategory.vegetables);
      expect(parsed.ingredient.imageUrl, 'https://example.com/spinach.jpg');
      expect(parsed.quantity, 200);
      expect(parsed.unit, 'g');
      expect(parsed.hasExpirationDate, isTrue);
      expect(parsed.expirationDate, expiry);
      expect(parsed.addedDate, added);
      expect(parsed.barcode, '3760123456789');
    });

    test('fromMap supports ISO dates and null expirationDate', () {
      final parsed = FridgeItem.fromMap('fi_oil', const <String, dynamic>{
        'ingredientId': 'ing_olive_oil',
        'name': "Huile d'olive",
        'category': 'spices',
        'defaultUnit': 'ml',
        'quantity': 500,
        'unit': 'ml',
        'hasExpirationDate': false,
        'expirationDate': null,
        'addedDate': '2026-11-30T10:00:00.000',
      });

      expect(parsed.hasExpirationDate, isFalse);
      expect(parsed.addedDate, DateTime(2026, 11, 30, 10));
      expect(parsed.ingredient.category, IngredientCategory.spices);
    });
  });
}
