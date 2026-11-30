import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:recipemate/core/models/daily_nutrition.dart';
import 'package:recipemate/core/models/fridge_item.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/models/recipe_collection.dart';
import 'package:recipemate/core/models/recipe_completion.dart';
import 'package:recipemate/core/models/reminder.dart';
import 'package:recipemate/core/models/user_profile.dart';
import 'package:recipemate/core/utils/allergy_labels.dart';
import 'package:recipemate/core/utils/ingredient_matcher.dart';

/// Cloud Firestore reads and writes across RecipeMate domains.
///
/// Firestore structure (shared with the team):
/// - `users/{uid}`                              -> UserProfile fields
/// - `users/{uid}/favorites/{recipeId}`         -> favorite flag
/// - `users/{uid}/collections/{id}`             -> RecipeCollection
/// - `users/{uid}/reminders/{id}`               -> rappels et historique
/// - `users/{uid}/pantry/{itemId}`              -> FridgeItem (mon frigo)
/// - `users/{uid}/daily_nutrition/{dateKey}`    -> DailyNutrition
/// - `users/{uid}/recipe_completions/{id}`      -> RecipeCompletion
/// - `recipes/{recipeId}`                       -> Recipe (shared model)
class FirestoreService {
  FirestoreService({this._firestore});

  static const int _maxBatchOps = 400;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _userDoc(uid).collection('favorites');

  CollectionReference<Map<String, dynamic>> _collections(String uid) =>
      _userDoc(uid).collection('collections');

  CollectionReference<Map<String, dynamic>> _reminders(String uid) =>
      _userDoc(uid).collection('reminders');

  CollectionReference<Map<String, dynamic>> _pantry(String uid) =>
      _userDoc(uid).collection('pantry');

  CollectionReference<Map<String, dynamic>> _dailyNutrition(String uid) =>
      _userDoc(uid).collection('daily_nutrition');

  CollectionReference<Map<String, dynamic>> _recipeCompletions(String uid) =>
      _userDoc(uid).collection('recipe_completions');

  // --------------------------------------------------------------- Reminders

  /// Point 4 : écoute tous les rappels d'un utilisateur (à venir et passés).
  Stream<List<Reminder>> watchReminders(String uid) {
    return _reminders(uid)
        .orderBy('scheduledAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Reminder.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Point 4/7 : crée un rappel dans users/{uid}/reminders.
  Future<String> createReminder(String uid, Reminder reminder) async {
    final doc = _reminders(uid).doc();
    final stored = Reminder(
      id: doc.id,
      type: reminder.type,
      title: reminder.title,
      scheduledAt: reminder.scheduledAt,
      relatedId: reminder.relatedId,
      status: reminder.status,
      createdAt: reminder.createdAt,
      triggeredAt: reminder.triggeredAt,
    );
    await doc.set(stored.toMap());
    return doc.id;
  }

  /// Point 4 : met à jour le statut et ajoute triggeredAt quand la
  /// notification part, afin de conserver un historique fiable.
  Future<void> markReminderSent(
    String uid,
    String reminderId, {
    DateTime? triggeredAt,
  }) {
    return _reminders(uid).doc(reminderId).update(<String, Object?>{
      'status': ReminderStatus.sent.name,
      'triggeredAt': (triggeredAt ?? DateTime.now()).toIso8601String(),
    });
  }

  /// Point 7 : annule un rappel futur (il reste visible dans l'historique).
  Future<void> cancelReminder(String uid, String reminderId) {
    return _reminders(uid)
        .doc(reminderId)
        .update(<String, Object?>{'status': ReminderStatus.cancelled.name});
  }

  Future<void> deleteReminder(String uid, String reminderId) =>
      _reminders(uid).doc(reminderId).delete();

  // ---------------------------------------------------------------- Profile

  Future<UserProfile?> getUserProfile(String uid) async {
    final doc = await _userDoc(uid).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return _profileFromMap(uid, doc.data()!);
  }

  Stream<UserProfile?> watchUserProfile(String uid) {
    return _userDoc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return _profileFromMap(uid, doc.data()!);
    });
  }

  Future<void> saveUserProfile(UserProfile profile) {
    return _userDoc(profile.id)
        .set(_profileToMap(profile), SetOptions(merge: true));
  }

  /// Point 5 : à l'inscription, écrit un profil totalement vide (seul le nom
  /// est éventuellement pré-rempli) avec createdAt = serverTimestamp().
  Future<void> createEmptyProfile({
    required String uid,
    String? displayName,
    String? email,
    String? photoUrl,
  }) {
    return _userDoc(uid).set(<String, Object?>{
      'displayName': displayName,
      'name': displayName ?? '',
      'email': email ?? '',
      'photoUrl': photoUrl,
      'age': null,
      'weight': null,
      'height': null,
      'goal': null,
      'bio': '',
      'diets': <String>[],
      'allergies': <String>[],
      'excludedIngredients': <String>[],
      'dailyCalories': null,
      'dailyProtein': null,
      'dailyCarbs': null,
      'dailyFat': null,
      'calorieGoal': null,
      'proteinGoal': null,
      'carbsGoal': null,
      'fatGoal': null,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteUserProfile(String uid) => _userDoc(uid).delete();

  /// Firestore does not cascade deletes from the client: each subcollection
  /// document must be deleted explicitly before the user document.
  /// Called by the settings screen after the Firebase Auth account is removed.
  Future<void> deleteUserData(String uid) async {
    final refsByPath = <String, DocumentReference<Map<String, dynamic>>>{};

    final subcollections = <CollectionReference<Map<String, dynamic>>>[
      _favorites(uid),
      _collections(uid),
      _reminders(uid),
      _pantry(uid),
      _dailyNutrition(uid),
      _recipeCompletions(uid),
    ];

    for (final collection in subcollections) {
      final snapshot = await collection.get();
      for (final doc in snapshot.docs) {
        refsByPath[doc.reference.path] = doc.reference;
      }
    }

    final ownByCreator = await _db
        .collection('recipes')
        .where('creatorId', isEqualTo: uid)
        .get();
    for (final doc in ownByCreator.docs) {
      refsByPath[doc.reference.path] = doc.reference;
    }

    final ownByAuthor = await _db
        .collection('recipes')
        .where('authorId', isEqualTo: uid)
        .get();
    for (final doc in ownByAuthor.docs) {
      refsByPath[doc.reference.path] = doc.reference;
    }

    final refs = <DocumentReference<Map<String, dynamic>>>[
      ...refsByPath.values,
      _userDoc(uid),
    ];

    await _commitInChunks<DocumentReference<Map<String, dynamic>>>(
      refs,
      (batch, ref) => batch.delete(ref),
    );
  }

  Future<void> _commitInChunks<T>(
    List<T> items,
    void Function(WriteBatch batch, T item) apply,
  ) async {
    for (var start = 0; start < items.length; start += _maxBatchOps) {
      final end = (start + _maxBatchOps < items.length)
          ? start + _maxBatchOps
          : items.length;
      final batch = _db.batch();
      for (var i = start; i < end; i++) {
        apply(batch, items[i]);
      }
      await batch.commit();
    }
  }

  Map<String, Object?> _profileToMap(UserProfile profile) => <String, Object?>{
    'displayName': profile.displayName ?? profile.name,
    'name': profile.name,
    'email': profile.email,
    'photoUrl': profile.photoUrl,
    'age': profile.age,
    'weight': profile.weight,
    'height': profile.height,
    'goal': profile.goal,
    'bio': profile.bio,
    'diets': profile.diets,
    // Point A5 : on répare « Guten » en « Gluten » avant chaque écriture.
    'allergies': AllergyLabels.correctAll(profile.allergies),
    'excludedIngredients': AllergyLabels.correctAll(
      profile.excludedIngredients,
    ),
    // Point 5 : les deux jeux de clés sont écrits pour rester compatibles
    // avec l'ancien code tout en exposant les champs demandés.
    'dailyCalories': profile.calorieGoal,
    'dailyProtein': profile.proteinGoal,
    'dailyCarbs': profile.carbsGoal,
    'dailyFat': profile.fatGoal,
    'calorieGoal': profile.calorieGoal,
    'proteinGoal': profile.proteinGoal,
    'carbsGoal': profile.carbsGoal,
    'fatGoal': profile.fatGoal,
  };

  UserProfile _profileFromMap(String uid, Map<String, dynamic> map) {
    // Point 5 : aucune valeur d'exemple. Les champs absents restent vides.
    final goal = map['calorieGoal'] as num? ?? map['dailyCalories'] as num?;
    final protein = map['proteinGoal'] as num? ?? map['dailyProtein'] as num?;
    final carbs = map['carbsGoal'] as num? ?? map['dailyCarbs'] as num?;
    final fat = map['fatGoal'] as num? ?? map['dailyFat'] as num?;
    final name = map['displayName'] as String? ?? map['name'] as String? ?? '';

    return UserProfile(
      id: uid,
      name: name,
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String?,
      photoUrl: map['photoUrl'] as String?,
      age: (map['age'] as num?)?.toInt(),
      weight: (map['weight'] as num?)?.toDouble(),
      height: (map['height'] as num?)?.toDouble(),
      goal: map['goal'] as String?,
      bio: map['bio'] as String? ?? '',
      diets: (map['diets'] as List<dynamic>? ?? const <dynamic>[])
          .map((dynamic value) => value.toString())
          .toList(),
      // Point A5 : correction à la lecture pour les documents déjà enregistrés.
      allergies: AllergyLabels.correctAll(map['allergies'] as List<dynamic>?),
      excludedIngredients: AllergyLabels.correctAll(
        map['excludedIngredients'] as List<dynamic>?,
      ),
      calorieGoal: goal?.toInt(),
      proteinGoal: protein?.toDouble(),
      carbsGoal: carbs?.toDouble(),
      fatGoal: fat?.toDouble(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // --------------------------------------------------------------- Favorites

  Stream<List<String>> watchFavoriteIds(String uid) {
    return _favorites(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => doc.data()['recipeId'] as String? ?? doc.id)
          .toList(),
    );
  }

  Future<bool> isFavorite(String uid, String recipeId) async {
    final doc = await _favorites(uid).doc(recipeId).get();
    return doc.exists;
  }

  /// Point B1 : bascule atomique du favori.
  ///
  /// Une transaction évite qu'un double tap ajoute puis supprime deux fois le
  /// même document : le stream Firestore met ensuite l'écran à jour sans
  /// rechargement manuel.
  Future<void> toggleFavorite(String uid, String recipeId) {
    return _db.runTransaction<void>((transaction) async {
      final reference = _favorites(uid).doc(recipeId);
      final snapshot = await transaction.get(reference);
      if (snapshot.exists) {
        transaction.delete(reference);
      } else {
        transaction.set(reference, <String, Object?>{
          'recipeId': recipeId,
          // Point B1 : horodatage serveur demandé pour les favoris.
          'addedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> setFavorite(
    String uid,
    String recipeId, {
    required bool isFavorite,
  }) {
    final doc = _favorites(uid).doc(recipeId);
    if (!isFavorite) {
      return doc.delete();
    }
    return doc.set(<String, Object?>{
      'recipeId': recipeId,
      'addedAt': FieldValue.serverTimestamp(),
      // Clé historique conservée pour les anciennes versions de l'application.
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ------------------------------------------------------------------ Pantry

  Stream<List<FridgeItem>> watchPantry(String uid) {
    return _pantry(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => FridgeItem.fromMap(doc.id, doc.data()))
          .toList(growable: false),
    );
  }

  Future<void> upsertPantryItem(String uid, FridgeItem item) {
    final doc = item.id.isEmpty
        ? _pantry(uid).doc()
        : _pantry(uid).doc(item.id);
    return doc.set(item.toMap(), SetOptions(merge: true));
  }

  Future<void> deletePantryItem(String uid, String itemId) =>
      _pantry(uid).doc(itemId).delete();

  Future<void> seedDefaultPantryIfEmpty(
    String uid,
    List<FridgeItem> defaults,
  ) async {
    if (defaults.isEmpty) {
      return;
    }
    final existing = await _pantry(uid).limit(1).get();
    if (existing.docs.isNotEmpty) {
      return;
    }
    await _commitInChunks<FridgeItem>(defaults, (batch, item) {
      final doc = item.id.isEmpty
          ? _pantry(uid).doc()
          : _pantry(uid).doc(item.id);
      batch.set(doc, item.toMap());
    });
  }

  // --------------------------------------------------------- Daily Nutrition

  Stream<DailyNutrition> watchDailyNutrition(String uid, String dateKey) {
    return _dailyNutrition(uid).doc(dateKey).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) {
        return DailyNutrition(dateKey: dateKey);
      }
      return DailyNutrition.fromMap(<String, dynamic>{
        'dateKey': dateKey,
        ...data,
      });
    });
  }

  // ------------------------------------------------------ Recipe Completions

  Stream<List<RecipeCompletion>> watchRecipeCompletions(
    String uid, {
    int limit = 20,
  }) {
    return _recipeCompletions(uid)
        .orderBy('completedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => RecipeCompletion.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  /// Atomically records a completed recipe, increments today's nutrition totals,
  /// and deducts or deletes matched ingredients from `users/{uid}/pantry`.
  Future<void> recordCookingCompletion({
    required String uid,
    required Recipe recipe,
    required int servings,
    required List<FridgeItem> currentPantry,
  }) async {
    final now = DateTime.now();
    final todayDateKey = DailyNutrition.dateKeyFor(now);
    final safeServings = servings <= 0 ? 1 : servings;
    final baseServings = recipe.servings <= 0 ? 1 : recipe.servings;
    final ingredientRatio = safeServings / baseServings;

    final addedCalories = recipe.calories.toDouble() * safeServings;
    final addedProtein = recipe.proteinGrams * safeServings;
    final addedCarbs = recipe.carbsGrams * safeServings;
    final addedFat = recipe.fatGrams * safeServings;
    final addedFiber = recipe.fiberGrams * safeServings;

    final batch = _db.batch();
    final completionDoc = _recipeCompletions(uid).doc();
    final completion = RecipeCompletion(
      id: completionDoc.id,
      recipeId: recipe.id,
      recipeTitle: recipe.title,
      completedAt: now,
      servings: safeServings,
      calories: addedCalories,
      proteinGrams: addedProtein,
      carbsGrams: addedCarbs,
      fatGrams: addedFat,
      dateKey: todayDateKey,
    );
    batch
      ..set(completionDoc, completion.toMap())
      ..set(_dailyNutrition(uid).doc(todayDateKey), <String, Object?>{
        'dateKey': todayDateKey,
        'calories': FieldValue.increment(addedCalories),
        'proteinGrams': FieldValue.increment(addedProtein),
        'carbsGrams': FieldValue.increment(addedCarbs),
        'fatGrams': FieldValue.increment(addedFat),
        'fiberGrams': FieldValue.increment(addedFiber),
        'completedRecipes': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

    final remainingById = <String, double>{};
    for (final needed in recipe.ingredients) {
      final matched = IngredientMatcher.findMatchingFridgeItem(
        needed,
        currentPantry,
      );
      if (matched == null || matched.id.isEmpty) {
        continue;
      }
      final currentQty = remainingById[matched.id] ?? matched.quantity;
      final deductedQty = needed.quantity * ingredientRatio;
      remainingById[matched.id] = currentQty - deductedQty;
    }

    for (final entry in remainingById.entries) {
      final doc = _pantry(uid).doc(entry.key);
      if (entry.value <= 0) {
        batch.delete(doc);
      } else {
        batch.update(doc, <String, Object?>{'quantity': entry.value});
      }
    }

    await batch.commit();
  }

  // ------------------------------------------------------------- Collections

  Stream<List<RecipeCollection>> watchCollections(String uid) {
    return _collections(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => RecipeCollection.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<RecipeCollection> createCollection(String uid, String name) async {
    final doc = await _collections(uid).add(<String, Object?>{
      'name': name.trim(),
      'recipeIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
    return RecipeCollection(
      id: doc.id,
      name: name.trim(),
      recipeIds: const <String>[],
      createdAt: DateTime.now(),
    );
  }

  Future<void> deleteCollection(String uid, String collectionId) =>
      _collections(uid).doc(collectionId).delete();

  Future<void> renameCollection(String uid, String collectionId, String name) =>
      _collections(uid)
          .doc(collectionId)
          .update(<String, Object?>{'name': name.trim()});

  Future<void> updateRecipeIds(
    String uid,
    String collectionId,
    List<String> recipeIds,
  ) =>
      _collections(uid)
          .doc(collectionId)
          .update(<String, Object?>{'recipeIds': recipeIds});

  /// Point B1 : ajoute la même recette à plusieurs collections d'un coup.
  /// `arrayUnion` rend l'opération idempotente (pas de doublon sur un second
  /// tap) et le batch garantit que toutes les collections sont mises à jour.
  Future<void> addRecipeToCollections(
    String uid,
    String recipeId,
    Iterable<String> collectionIds,
  ) async {
    final batch = _db.batch();
    for (final collectionId in collectionIds) {
      batch.update(_collections(uid).doc(collectionId), <String, Object?>{
        'recipeIds': FieldValue.arrayUnion(<String>[recipeId]),
      });
    }
    await batch.commit();
  }

  // ----------------------------------------------------------------- Recipes

  /// Point B2 : enregistre tous les champs demandés dans `recipes/{id}`.
  ///
  /// `authorId` est imposé côté serveur de données avec l'UID connecté, et
  /// `creatorId` est conservé pour rester compatible avec les règles Firestore
  /// et les écrans existants. `createdAt` est un timestamp serveur.
  Future<void> saveRecipe({required String uid, required Recipe recipe}) {
    final stored = recipe.copyWith(authorId: uid);
    return _db.collection('recipes').doc(recipe.id).set(<String, Object?>{
      ...stored.toMap(),
      'creatorId': uid,
      'authorId': uid,
      'isPublic': stored.isPublic,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Recipe?> getRecipeById(String recipeId) async {
    final doc = await _db.collection('recipes').doc(recipeId).get();
    final data = doc.data();
    if (!doc.exists || data == null) {
      return null;
    }
    return Recipe.fromMap(doc.id, data);
  }

  Stream<List<Recipe>> watchUserRecipes(String uid) {
    return _db
        .collection('recipes')
        .where('creatorId', isEqualTo: uid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Recipe.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Point B1 : les favoris et collections peuvent référencer des recettes
  /// publiques d'autres utilisateurs. On filtre `isPublic == true` pour
  /// respecter les règles de sécurité Firestore.
  Stream<List<Recipe>> watchSharedRecipes() {
    return _db
        .collection('recipes')
        .where('isPublic', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Recipe.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }
}
