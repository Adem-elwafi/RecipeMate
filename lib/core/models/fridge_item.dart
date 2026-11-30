import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:recipemate/core/models/ingredient.dart';
import 'package:recipemate/core/utils/recipe_keywords.dart';

/// An ingredient stored in the user's fridge with expiration tracking.
@immutable
class FridgeItem {
  const FridgeItem({
    required this.id,
    required this.ingredient,
    required this.quantity,
    required this.unit,
    required this.expirationDate,
    this.hasExpirationDate = true,
    DateTime? addedDate,
    this.barcode,
  }) : addedDate = addedDate ?? expirationDate;

  factory FridgeItem.fromMap(String id, Map<String, dynamic> map) {
    final categoryName = map['category'] as String? ?? 'other';
    final category = IngredientCategory.values.firstWhere(
      (value) => value.name == categoryName,
      orElse: () => IngredientCategory.other,
    );
    final name = map['name'] as String? ?? '';
    final unit = map['unit'] as String? ?? 'g';
    final defaultUnit = map['defaultUnit'] as String? ?? unit;
    final rawExpiry = map['expirationDate'] ?? map['expiryDate'];
    final parsedExpiry = _parseDateTime(rawExpiry);
    final hasExpirationDate =
        map['hasExpirationDate'] as bool? ?? (rawExpiry != null);
    final effectiveExpiry =
        parsedExpiry ?? DateTime.now().add(const Duration(days: 30));
    final parsedAdded = _parseDateTime(map['addedDate']) ?? effectiveExpiry;

    return FridgeItem(
      id: id,
      ingredient: Ingredient(
        id: map['ingredientId'] as String? ?? id,
        name: name,
        category: category,
        defaultUnit: defaultUnit,
        imageUrl: map['imageUrl'] as String?,
      ),
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unit: unit,
      expirationDate: effectiveExpiry,
      hasExpirationDate: hasExpirationDate,
      addedDate: parsedAdded,
      barcode: map['barcode'] as String?,
    );
  }

  final String id;
  final Ingredient ingredient;
  final double quantity;
  final String unit;
  final DateTime expirationDate;
  final bool hasExpirationDate;
  final DateTime addedDate;
  final String? barcode;

  /// Number of days remaining before expiration.
  int get daysUntilExpiration {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final exp = DateTime(
      expirationDate.year,
      expirationDate.month,
      expirationDate.day,
    );
    return exp.difference(today).inDays;
  }

  /// Whether the item expires in 3 days or fewer and is not yet expired.
  bool get isExpiringSoon =>
      hasExpirationDate && daysUntilExpiration >= 0 && daysUntilExpiration <= 3;

  /// Whether the item has already passed its expiration date.
  bool get isExpired => hasExpirationDate && daysUntilExpiration < 0;

  /// Human-friendly French expiration label.
  String get expirationLabel {
    if (!hasExpirationDate) {
      return 'Sans date';
    }
    final days = daysUntilExpiration;
    if (days < 0) {
      final abs = days.abs();
      return abs == 1 ? 'Périmé depuis hier' : 'Périmé depuis $abs jours';
    }
    if (days == 0) {
      return "Expire aujourd'hui";
    }
    if (days == 1) {
      return 'Expire demain';
    }
    return 'Expire dans $days jours';
  }

  /// Compact French expiration label matching `06 · Mon frigo`.
  String get shortExpirationLabel {
    if (!hasExpirationDate) {
      return 'Sans date';
    }
    final days = daysUntilExpiration;
    if (days < 0) {
      return 'Périmé';
    }
    if (days == 0) {
      return "Expire aujourd'hui";
    }
    if (days == 1) {
      return 'Expire demain';
    }
    return 'Expire dans $days j';
  }

  /// Formatted date in French (e.g. 18 nov. 2026).
  String get formattedDate {
    if (!hasExpirationDate) {
      return 'Sans date';
    }
    return DateFormat('d MMM yyyy', 'fr_FR').format(expirationDate);
  }

  FridgeItem copyWith({
    String? id,
    Ingredient? ingredient,
    double? quantity,
    String? unit,
    DateTime? expirationDate,
    bool? hasExpirationDate,
    DateTime? addedDate,
    String? barcode,
  }) {
    return FridgeItem(
      id: id ?? this.id,
      ingredient: ingredient ?? this.ingredient,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      expirationDate: expirationDate ?? this.expirationDate,
      hasExpirationDate: hasExpirationDate ?? this.hasExpirationDate,
      addedDate: addedDate ?? this.addedDate,
      barcode: barcode ?? this.barcode,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'ingredientId': ingredient.id,
    'name': ingredient.name,
    'normalizedName': RecipeKeywords.normalize(ingredient.name),
    'category': ingredient.category.name,
    'defaultUnit': ingredient.defaultUnit,
    'imageUrl': ingredient.imageUrl,
    'barcode': barcode,
    'quantity': quantity,
    'unit': unit,
    'hasExpirationDate': hasExpirationDate,
    'expirationDate': hasExpirationDate
        ? Timestamp.fromDate(expirationDate)
        : null,
    'addedDate': Timestamp.fromDate(addedDate),
  };

  static DateTime? _parseDateTime(Object? raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is String) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FridgeItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
