import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recipemate/core/data/mock_data.dart';
import 'package:recipemate/core/data/recipe_api.dart';
import 'package:recipemate/core/models/daily_nutrition.dart';
import 'package:recipemate/core/models/fridge_item.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/models/recipe_collection.dart';
import 'package:recipemate/core/models/recipe_completion.dart';
import 'package:recipemate/core/models/reminder.dart';
import 'package:recipemate/core/models/user_profile.dart';
import 'package:recipemate/core/services/auth_service.dart';
import 'package:recipemate/core/services/favorites_service.dart';
import 'package:recipemate/core/services/firebase_service.dart';
import 'package:recipemate/core/services/firestore_service.dart';
import 'package:recipemate/core/services/imgbb_service.dart';
import 'package:recipemate/core/services/notification_service.dart';
import 'package:recipemate/core/services/storage_service.dart';
import 'package:recipemate/core/utils/ingredient_matcher.dart';

/// Whether Firebase has been initialized and Firestore-backed streams are safe
/// to subscribe to. Can be overridden in tests.
final firebaseAvailableProvider = Provider<bool>(
  (ref) => FirebaseService.isAvailable,
);

/// Service providers. Widgets depend on these, never on Firebase directly.
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);

final imgbbServiceProvider = Provider<ImgBBService>((ref) {
  final service = ImgBBService();
  ref.onDispose(service.dispose);
  return service;
});

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(imgbbService: ref.watch(imgbbServiceProvider)),
);

/// Point 4/7 : service de notifications locales.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

/// Streams are provided by Riverpod so screens rebuild automatically when
/// the authenticated user or a Firestore document changes.
final authStateProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) {
    return Stream<User?>.value(null);
  }
  return ref.watch(authServiceProvider).authStateChanges();
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

/// Point A : les écrans n'ont besoin que de l'identifiant, pas de l'objet
/// Firebase `User`. Ce provider facilite aussi les tests de widget sans
/// session Firebase réelle.
final currentUidProvider = Provider<String?>((ref) {
  return ref.watch(currentUserProvider)?.uid;
});

final favoritesServiceProvider = Provider<FavoritesService>((ref) {
  return FavoritesService(
    firestore: ref.watch(firestoreServiceProvider),
    currentUid: () => ref.read(currentUserProvider)?.uid,
  );
});

final userProfileProvider = StreamProvider.family<UserProfile?, String>((
  ref,
  uid,
) {
  return ref.watch(firestoreServiceProvider).watchUserProfile(uid);
});

/// Active authenticated user's profile, or `null` when signed out / loading.
final activeUserProfileProvider = Provider<UserProfile?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    return null;
  }
  return ref.watch(userProfileProvider(uid)).valueOrNull;
});

final favoriteIdsProvider = StreamProvider.family<List<String>, String>((
  ref,
  uid,
) {
  return ref.watch(firestoreServiceProvider).watchFavoriteIds(uid);
});

final collectionsProvider =
    StreamProvider.family<List<RecipeCollection>, String>((ref, uid) {
      return ref.watch(firestoreServiceProvider).watchCollections(uid);
    });

final userRecipesProvider = StreamProvider.family<List<Recipe>, String>((
  ref,
  uid,
) {
  return ref.watch(firestoreServiceProvider).watchUserRecipes(uid);
});

/// Point B1 : recettes partagées `recipes/{id}`, utilisées pour résoudre les
/// identifiants présents dans les favoris et les collections.
final sharedRecipesProvider = StreamProvider<List<Recipe>>((ref) {
  return ref.watch(firestoreServiceProvider).watchSharedRecipes();
});

/// Point 4 : rappels à venir et passés, lus depuis Firestore.
final remindersProvider = StreamProvider.family<List<Reminder>, String>((
  ref,
  uid,
) {
  return ref.watch(firestoreServiceProvider).watchReminders(uid);
});

// ---------------------------------------------------------------------- Pantry

final pantryStreamProvider = StreamProvider.family<List<FridgeItem>, String>((
  ref,
  uid,
) {
  return ref.watch(firestoreServiceProvider).watchPantry(uid);
});

/// In-memory pantry fallback used when signed out or when Firebase is
/// unavailable (e.g., offline mode and widget tests).
class LocalPantryNotifier extends Notifier<List<FridgeItem>> {
  @override
  List<FridgeItem> build() => List<FridgeItem>.of(MockData.initialFridgeItems);

  void upsertItem(FridgeItem item) {
    final index = state.indexWhere((existing) => existing.id == item.id);
    if (index == -1) {
      state = <FridgeItem>[item, ...state];
    } else {
      final updated = List<FridgeItem>.of(state);
      updated[index] = item;
      state = updated;
    }
  }

  void deleteItem(String id) {
    state = state.where((item) => item.id != id).toList();
  }

  void restoreItem(FridgeItem item) {
    if (state.any((existing) => existing.id == item.id)) {
      return;
    }
    state = <FridgeItem>[item, ...state];
  }

  void consumeForRecipe(Recipe recipe, {required int servings}) {
    final safeServings = servings <= 0 ? 1 : servings;
    final baseServings = recipe.servings <= 0 ? 1 : recipe.servings;
    final ratio = safeServings / baseServings;
    final items = List<FridgeItem>.of(state);

    for (final needed in recipe.ingredients) {
      final matched = IngredientMatcher.findMatchingFridgeItem(needed, items);
      if (matched == null) {
        continue;
      }
      final index = items.indexWhere((item) => item.id == matched.id);
      if (index == -1) {
        continue;
      }
      final remaining = items[index].quantity - (needed.quantity * ratio);
      if (remaining <= 0) {
        items.removeAt(index);
      } else {
        items[index] = items[index].copyWith(quantity: remaining);
      }
    }

    state = items;
  }
}

final localPantryProvider =
    NotifierProvider<LocalPantryNotifier, List<FridgeItem>>(
      LocalPantryNotifier.new,
    );

/// Unified pantry controller backed by Firestore when authenticated and
/// Firebase is available, or by [localPantryProvider] offline / in tests.
class PantryController extends AsyncNotifier<List<FridgeItem>> {
  @override
  FutureOr<List<FridgeItem>> build() {
    final uid = ref.watch(currentUidProvider);
    final isFirebaseAvailable = ref.watch(firebaseAvailableProvider);
    if (uid != null && isFirebaseAvailable) {
      final asyncItems = ref.watch(pantryStreamProvider(uid));
      if (asyncItems.hasValue) {
        return asyncItems.requireValue;
      }
      return ref.watch(pantryStreamProvider(uid).future);
    }
    return ref.watch(localPantryProvider);
  }

  Future<void> upsertItem(FridgeItem item) async {
    final uid = ref.read(currentUidProvider);
    final isFirebaseAvailable = ref.read(firebaseAvailableProvider);
    if (uid != null && isFirebaseAvailable) {
      await ref.read(firestoreServiceProvider).upsertPantryItem(uid, item);
      return;
    }
    ref.read(localPantryProvider.notifier).upsertItem(item);
  }

  Future<void> deleteItem(String id) async {
    final uid = ref.read(currentUidProvider);
    final isFirebaseAvailable = ref.read(firebaseAvailableProvider);
    if (uid != null && isFirebaseAvailable) {
      await ref.read(firestoreServiceProvider).deletePantryItem(uid, id);
      return;
    }
    ref.read(localPantryProvider.notifier).deleteItem(id);
  }

  Future<void> restoreItem(FridgeItem item) async {
    final uid = ref.read(currentUidProvider);
    final isFirebaseAvailable = ref.read(firebaseAvailableProvider);
    if (uid != null && isFirebaseAvailable) {
      await ref.read(firestoreServiceProvider).upsertPantryItem(uid, item);
      return;
    }
    ref.read(localPantryProvider.notifier).restoreItem(item);
  }

  Future<void> consumeForRecipe(Recipe recipe, {int? servings}) async {
    final usedServings = servings ?? recipe.servings;
    final uid = ref.read(currentUidProvider);
    final isFirebaseAvailable = ref.read(firebaseAvailableProvider);
    if (uid != null && isFirebaseAvailable) {
      final current = state.valueOrNull ?? const <FridgeItem>[];
      await ref
          .read(firestoreServiceProvider)
          .recordCookingCompletion(
            uid: uid,
            recipe: recipe,
            servings: usedServings,
            currentPantry: current,
          );
      return;
    }
    final localPantry = ref.read(localPantryProvider.notifier);
    final localNutrition = ref.read(localDailyNutritionProvider.notifier);
    final localCompletions = ref.read(localCompletionsProvider.notifier);
    localPantry.consumeForRecipe(recipe, servings: usedServings);
    localNutrition.addRecipeNutrition(recipe, servings: usedServings);
    localCompletions.addCompletion(recipe, servings: usedServings);
  }
}

final pantryControllerProvider =
    AsyncNotifierProvider<PantryController, List<FridgeItem>>(
      PantryController.new,
    );

/// Synchronous view of the current pantry items from [pantryControllerProvider].
final pantryItemsProvider = Provider<List<FridgeItem>>((ref) {
  return ref.watch(pantryControllerProvider).valueOrNull ??
      const <FridgeItem>[];
});

/// Pantry items expiring within 3 days (inclusive), sorted soonest first.
final expiringSoonItemsProvider = Provider<List<FridgeItem>>((ref) {
  final items = ref.watch(pantryItemsProvider);
  final expiring =
      items.where((item) => item.isExpiringSoon).toList(growable: false)
        ..sort((a, b) => a.expirationDate.compareTo(b.expirationDate));
  return List<FridgeItem>.unmodifiable(expiring);
});

// ------------------------------------------------------------- Recipe Catalog

/// Unified recipe catalog merging mock recipes, TheMealDB cache, public
/// Firestore recipes, and the signed-in user's own Firestore recipes.
/// Firestore records take precedence when IDs overlap.
final allCatalogRecipesProvider = Provider<List<Recipe>>((ref) {
  final uid = ref.watch(currentUidProvider);
  final isFirebaseAvailable = ref.watch(firebaseAvailableProvider);

  final sharedRecipes = isFirebaseAvailable
      ? (ref.watch(sharedRecipesProvider).valueOrNull ?? const <Recipe>[])
      : const <Recipe>[];
  final userRecipes = (uid != null && isFirebaseAvailable)
      ? (ref.watch(userRecipesProvider(uid)).valueOrNull ?? const <Recipe>[])
      : const <Recipe>[];

  final byId = <String, Recipe>{};
  for (final recipe in MockData.recipes) {
    byId.putIfAbsent(recipe.id, () => recipe);
  }
  for (final recipe in apiRecipeCache.values) {
    byId.putIfAbsent(recipe.id, () => recipe);
  }
  for (final recipe in sharedRecipes) {
    byId[recipe.id] = recipe;
  }
  for (final recipe in userRecipes) {
    byId[recipe.id] = recipe;
  }
  return List<Recipe>.unmodifiable(byId.values);
});

/// Resolves a recipe by ID across [allCatalogRecipesProvider] and [apiRecipeCache].
final recipeByIdProvider = Provider.family<Recipe?, String>((ref, id) {
  final catalog = ref.watch(allCatalogRecipesProvider);
  for (final recipe in catalog) {
    if (recipe.id == id) {
      return recipe;
    }
  }
  return apiRecipeCache[id];
});

// ------------------------------------------------------------------- Favorites

class LocalFavoriteIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void toggle(String recipeId) {
    final next = Set<String>.of(state);
    if (!next.add(recipeId)) {
      next.remove(recipeId);
    }
    state = Set<String>.unmodifiable(next);
  }

  void setFavorite(String recipeId, {required bool isFavorite}) {
    final next = Set<String>.of(state);
    if (isFavorite) {
      next.add(recipeId);
    } else {
      next.remove(recipeId);
    }
    state = Set<String>.unmodifiable(next);
  }
}

final localFavoriteIdsProvider =
    NotifierProvider<LocalFavoriteIdsNotifier, Set<String>>(
      LocalFavoriteIdsNotifier.new,
    );

/// Set of favorite recipe IDs for the active user, with local fallback when
/// signed out or offline.
final favoriteIdsSetProvider = Provider<Set<String>>((ref) {
  final uid = ref.watch(currentUidProvider);
  final isFirebaseAvailable = ref.watch(firebaseAvailableProvider);
  if (uid != null && isFirebaseAvailable) {
    final ids = ref.watch(favoriteIdsProvider(uid)).valueOrNull;
    if (ids != null) {
      return Set<String>.unmodifiable(ids);
    }
    return const <String>{};
  }
  return ref.watch(localFavoriteIdsProvider);
});

/// Helper action for toggling favorites across Firestore and local fallback.
class FavoriteActions {
  const FavoriteActions(this._ref);

  final Ref _ref;

  Future<void> toggleFavorite(String recipeId) async {
    final uid = _ref.read(currentUidProvider);
    final isFirebaseAvailable = _ref.read(firebaseAvailableProvider);
    if (uid != null && isFirebaseAvailable) {
      await _ref.read(firestoreServiceProvider).toggleFavorite(uid, recipeId);
      return;
    }
    _ref.read(localFavoriteIdsProvider.notifier).toggle(recipeId);
  }

  Future<void> setFavorite(String recipeId, {required bool isFavorite}) async {
    final uid = _ref.read(currentUidProvider);
    final isFirebaseAvailable = _ref.read(firebaseAvailableProvider);
    if (uid != null && isFirebaseAvailable) {
      await _ref
          .read(firestoreServiceProvider)
          .setFavorite(uid, recipeId, isFavorite: isFavorite);
      return;
    }
    _ref
        .read(localFavoriteIdsProvider.notifier)
        .setFavorite(recipeId, isFavorite: isFavorite);
  }
}

final favoriteActionsProvider = Provider<FavoriteActions>(FavoriteActions.new);

// ----------------------------------------------- Daily Nutrition & Completions

class LocalDailyNutritionNotifier extends Notifier<DailyNutrition> {
  @override
  DailyNutrition build() =>
      DailyNutrition(dateKey: DailyNutrition.dateKeyFor(DateTime.now()));

  void addRecipeNutrition(Recipe recipe, {int? servings}) {
    final safeServings = (servings ?? recipe.servings) <= 0
        ? 1
        : (servings ?? recipe.servings);
    final todayKey = DailyNutrition.dateKeyFor(DateTime.now());
    final current = state.dateKey == todayKey
        ? state
        : DailyNutrition(dateKey: todayKey);
    state = current.copyWith(
      dateKey: todayKey,
      calories: current.calories + (recipe.calories.toDouble() * safeServings),
      proteinGrams: current.proteinGrams + (recipe.proteinGrams * safeServings),
      carbsGrams: current.carbsGrams + (recipe.carbsGrams * safeServings),
      fatGrams: current.fatGrams + (recipe.fatGrams * safeServings),
      fiberGrams: current.fiberGrams + (recipe.fiberGrams * safeServings),
      completedRecipes: current.completedRecipes + 1,
    );
  }
}

final localDailyNutritionProvider =
    NotifierProvider<LocalDailyNutritionNotifier, DailyNutrition>(
      LocalDailyNutritionNotifier.new,
    );

class LocalCompletionsNotifier extends Notifier<List<RecipeCompletion>> {
  @override
  List<RecipeCompletion> build() => const <RecipeCompletion>[];

  void addCompletion(Recipe recipe, {int? servings}) {
    final now = DateTime.now();
    final safeServings = (servings ?? recipe.servings) <= 0
        ? 1
        : (servings ?? recipe.servings);
    final completion = RecipeCompletion(
      id: 'local_${now.microsecondsSinceEpoch}',
      recipeId: recipe.id,
      recipeTitle: recipe.title,
      completedAt: now,
      servings: safeServings,
      calories: recipe.calories.toDouble() * safeServings,
      proteinGrams: recipe.proteinGrams * safeServings,
      carbsGrams: recipe.carbsGrams * safeServings,
      fatGrams: recipe.fatGrams * safeServings,
      dateKey: DailyNutrition.dateKeyFor(now),
    );
    state = List<RecipeCompletion>.unmodifiable(<RecipeCompletion>[
      completion,
      ...state,
    ]);
  }
}

final localCompletionsProvider =
    NotifierProvider<LocalCompletionsNotifier, List<RecipeCompletion>>(
      LocalCompletionsNotifier.new,
    );

final dailyNutritionStreamProvider =
    StreamProvider.family<DailyNutrition, ({String uid, String dateKey})>((
      ref,
      args,
    ) {
      return ref
          .watch(firestoreServiceProvider)
          .watchDailyNutrition(args.uid, args.dateKey);
    });

final recentCompletionsStreamProvider =
    StreamProvider.family<List<RecipeCompletion>, String>((ref, uid) {
      return ref.watch(firestoreServiceProvider).watchRecipeCompletions(uid);
    });

/// Today's aggregated nutrition totals, stream-backed when signed in with
/// Firebase available, or using [localDailyNutritionProvider] offline.
final todayNutritionProvider = Provider<DailyNutrition>((ref) {
  final uid = ref.watch(currentUidProvider);
  final isFirebaseAvailable = ref.watch(firebaseAvailableProvider);
  final todayKey = DailyNutrition.dateKeyFor(DateTime.now());
  if (uid != null && isFirebaseAvailable) {
    return ref
            .watch(dailyNutritionStreamProvider((uid: uid, dateKey: todayKey)))
            .valueOrNull ??
        DailyNutrition(dateKey: todayKey);
  }
  return ref.watch(localDailyNutritionProvider);
});

/// Recent recipe completions (newest first), stream-backed when signed in with
/// Firebase available, or using [localCompletionsProvider] offline.
final recentCompletionsProvider = Provider<List<RecipeCompletion>>((ref) {
  final uid = ref.watch(currentUidProvider);
  final isFirebaseAvailable = ref.watch(firebaseAvailableProvider);
  if (uid != null && isFirebaseAvailable) {
    return ref.watch(recentCompletionsStreamProvider(uid)).valueOrNull ??
        const <RecipeCompletion>[];
  }
  return ref.watch(localCompletionsProvider);
});
