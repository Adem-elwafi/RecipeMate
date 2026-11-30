# Graph Report - RecipeMate  (2026-11-30)

## Corpus Check
- 171 files · ~108,291 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1313 nodes · 1942 edges · 88 communities detected
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 5 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `bc66f170`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- [[_COMMUNITY_Community 0|Community 0]]
- [[_COMMUNITY_Community 1|Community 1]]
- [[_COMMUNITY_Community 2|Community 2]]
- [[_COMMUNITY_Community 3|Community 3]]
- [[_COMMUNITY_Community 4|Community 4]]
- [[_COMMUNITY_Community 5|Community 5]]
- [[_COMMUNITY_Community 6|Community 6]]
- [[_COMMUNITY_Community 7|Community 7]]
- [[_COMMUNITY_Community 8|Community 8]]
- [[_COMMUNITY_Community 9|Community 9]]
- [[_COMMUNITY_Community 10|Community 10]]
- [[_COMMUNITY_Community 11|Community 11]]
- [[_COMMUNITY_Community 12|Community 12]]
- [[_COMMUNITY_Community 13|Community 13]]
- [[_COMMUNITY_Community 14|Community 14]]
- [[_COMMUNITY_Community 15|Community 15]]
- [[_COMMUNITY_Community 16|Community 16]]
- [[_COMMUNITY_Community 17|Community 17]]
- [[_COMMUNITY_Community 18|Community 18]]
- [[_COMMUNITY_Community 19|Community 19]]
- [[_COMMUNITY_Community 20|Community 20]]
- [[_COMMUNITY_Community 21|Community 21]]
- [[_COMMUNITY_Community 22|Community 22]]
- [[_COMMUNITY_Community 23|Community 23]]
- [[_COMMUNITY_Community 24|Community 24]]
- [[_COMMUNITY_Community 25|Community 25]]
- [[_COMMUNITY_Community 26|Community 26]]
- [[_COMMUNITY_Community 27|Community 27]]
- [[_COMMUNITY_Community 28|Community 28]]
- [[_COMMUNITY_Community 29|Community 29]]
- [[_COMMUNITY_Community 30|Community 30]]
- [[_COMMUNITY_Community 31|Community 31]]
- [[_COMMUNITY_Community 32|Community 32]]
- [[_COMMUNITY_Community 33|Community 33]]
- [[_COMMUNITY_Community 34|Community 34]]
- [[_COMMUNITY_Community 35|Community 35]]
- [[_COMMUNITY_Community 36|Community 36]]
- [[_COMMUNITY_Community 37|Community 37]]
- [[_COMMUNITY_Community 38|Community 38]]
- [[_COMMUNITY_Community 39|Community 39]]
- [[_COMMUNITY_Community 40|Community 40]]
- [[_COMMUNITY_Community 41|Community 41]]
- [[_COMMUNITY_Community 42|Community 42]]
- [[_COMMUNITY_Community 43|Community 43]]
- [[_COMMUNITY_Community 44|Community 44]]
- [[_COMMUNITY_Community 45|Community 45]]
- [[_COMMUNITY_Community 46|Community 46]]
- [[_COMMUNITY_Community 47|Community 47]]
- [[_COMMUNITY_Community 48|Community 48]]
- [[_COMMUNITY_Community 49|Community 49]]
- [[_COMMUNITY_Community 50|Community 50]]
- [[_COMMUNITY_Community 51|Community 51]]
- [[_COMMUNITY_Community 52|Community 52]]
- [[_COMMUNITY_Community 53|Community 53]]
- [[_COMMUNITY_Community 54|Community 54]]
- [[_COMMUNITY_Community 55|Community 55]]
- [[_COMMUNITY_Community 56|Community 56]]
- [[_COMMUNITY_Community 57|Community 57]]
- [[_COMMUNITY_Community 58|Community 58]]
- [[_COMMUNITY_Community 59|Community 59]]
- [[_COMMUNITY_Community 60|Community 60]]
- [[_COMMUNITY_Community 61|Community 61]]
- [[_COMMUNITY_Community 62|Community 62]]
- [[_COMMUNITY_Community 63|Community 63]]
- [[_COMMUNITY_Community 64|Community 64]]
- [[_COMMUNITY_Community 65|Community 65]]
- [[_COMMUNITY_Community 66|Community 66]]
- [[_COMMUNITY_Community 67|Community 67]]
- [[_COMMUNITY_Community 68|Community 68]]
- [[_COMMUNITY_Community 69|Community 69]]
- [[_COMMUNITY_Community 70|Community 70]]
- [[_COMMUNITY_Community 71|Community 71]]
- [[_COMMUNITY_Community 72|Community 72]]
- [[_COMMUNITY_Community 73|Community 73]]
- [[_COMMUNITY_Community 74|Community 74]]
- [[_COMMUNITY_Community 75|Community 75]]
- [[_COMMUNITY_Community 76|Community 76]]
- [[_COMMUNITY_Community 77|Community 77]]
- [[_COMMUNITY_Community 78|Community 78]]
- [[_COMMUNITY_Community 79|Community 79]]
- [[_COMMUNITY_Community 80|Community 80]]
- [[_COMMUNITY_Community 81|Community 81]]
- [[_COMMUNITY_Community 82|Community 82]]
- [[_COMMUNITY_Community 83|Community 83]]
- [[_COMMUNITY_Community 84|Community 84]]
- [[_COMMUNITY_Community 85|Community 85]]
- [[_COMMUNITY_Community 86|Community 86]]
- [[_COMMUNITY_Community 87|Community 87]]

## God Nodes (most connected - your core abstractions)
1. `package:flutter/material.dart` - 70 edges
2. `package:flutter_test/flutter_test.dart` - 52 edges
3. `package:flutter_riverpod/flutter_riverpod.dart` - 51 edges
4. `package:recipemate/core/theme/app_colors.dart` - 42 edges
5. `package:google_fonts/google_fonts.dart` - 35 edges
6. `package:recipemate/core/models/recipe.dart` - 32 edges
7. `package:recipemate/core/providers/app_providers.dart` - 31 edges
8. `package:recipemate/core/data/mock_data.dart` - 28 edges
9. `package:recipemate/core/theme/app_text_styles.dart` - 28 edges
10. `dart:async` - 24 edges

## Surprising Connections (you probably didn't know these)
- `OnCreate()` --calls--> `RegisterPlugins()`  [INFERRED]
  windows/runner/flutter_window.cpp → windows/flutter/generated_plugin_registrant.cc
- `OnCreate()` --calls--> `GetClientArea()`  [INFERRED]
  windows/runner/flutter_window.cpp → windows/runner/win32_window.cpp
- `OnCreate()` --calls--> `SetChildContent()`  [INFERRED]
  windows/runner/flutter_window.cpp → windows/runner/win32_window.cpp
- `wWinMain()` --calls--> `CreateAndAttachConsole()`  [INFERRED]
  windows/runner/main.cpp → windows/runner/utils.cpp
- `wWinMain()` --calls--> `GetCommandLineArguments()`  [INFERRED]
  windows/runner/main.cpp → windows/runner/utils.cpp

## Communities (103 total, 9 thin omitted)

### Community 0 - "Community 0"
Cohesion: 0.04
Nodes (51): _addToFridge, _AllergensCard, _backgroundColor, build, _buildLoadedContent, CircularProgressIndicator, Column, ConstrainedBox (+43 more)

### Community 1 - "Community 1"
Cohesion: 0.05
Nodes (35): logConfiguration, copyWith, DailyNutrition, dateKeyFor, Ingredient, IngredientCategory, RecipeIngredient, copyWith (+27 more)

### Community 2 - "Community 2"
Cohesion: 0.05
Nodes (42): build, Center, ClipRRect, _closeScanner, Container, _CornerBracketsPainter, _DemoBarcodeChip, _DetectedProductCard (+34 more)

### Community 3 - "Community 3"
Cohesion: 0.05
Nodes (40): _addExcludedIngredient, _ageLabel, build, Center, Column, Container, DietBadge, dispose (+32 more)

### Community 4 - "Community 4"
Cohesion: 0.06
Nodes (33): cancel, createAndSchedule, Duration, Exception, initialize, notificationId, NotificationService, schedule (+25 more)

### Community 5 - "Community 5"
Cohesion: 0.06
Nodes (29): addDailyNutrition, build, consumeIngredient, copyWith, recipeCompletionCount, RecipeDatabaseController, RecipeDatabaseState, recordRecipeCompletion (+21 more)

### Community 6 - "Community 6"
Cohesion: 0.06
Nodes (33): _activeCategory, _advancedFilters, Align, build, Center, ChoiceChip, ColoredBox, Column (+25 more)

### Community 7 - "Community 7"
Cohesion: 0.06
Nodes (31): _antiWasteBanner, BoxDecoration, build, _CalorieRing, _cardDecoration, _categories, ChoiceChip, ColoredBox (+23 more)

### Community 8 - "Community 8"
Cohesion: 0.07
Nodes (29): BoxDecoration, build, _cardDecoration, _circleButton, ColoredBox, Column, Container, DecoratedBox (+21 more)

### Community 9 - "Community 9"
Cohesion: 0.1
Nodes (20): OnboardingCompletedNotifier, main, _FakeFirestoreService, main, main, main, main, main (+12 more)

### Community 10 - "Community 10"
Cohesion: 0.11
Nodes (19): RegisterPlugins(), FlutterWindow(), OnCreate(), Create(), Destroy(), EnableFullDpiSupportIfAvailable(), GetClientArea(), GetThisFromHandle() (+11 more)

### Community 11 - "Community 11"
Cohesion: 0.07
Nodes (26): build, Center, _completeRecipe, _completionView, Container, CookingModeScreen, _CookingModeScreenState, dispose (+18 more)

### Community 12 - "Community 12"
Cohesion: 0.08
Nodes (24): build, Container, _cycleUnit, DateTime, _decrementQuantity, _defaultExpirationDate, dispose, FridgeQuickAddCard (+16 more)

### Community 13 - "Community 13"
Cohesion: 0.08
Nodes (24): AlertDialog, build, Card, Center, _closeCollection, _CollectionDetailView, _CollectionNameDialog, _CollectionNameDialogState (+16 more)

### Community 14 - "Community 14"
Cohesion: 0.08
Nodes (23): addCredentials, addProxyCredentials, _buildFridgeItem, _buildRecipe, buildTestApp, close, createHttpClient, DateTime (+15 more)

### Community 15 - "Community 15"
Cohesion: 0.09
Nodes (22): build, _buildBadgesCard, _buildButtonsCard, _buildColorsGrid, _buildMacroRingsCard, _buildMatchBarCard, _buildRecipeCardsSection, _buildSectionHeader (+14 more)

### Community 16 - "Community 16"
Cohesion: 0.09
Nodes (21): AddRecipeScreen, _AddRecipeScreenState, build, Card, dispose, FeaturePlaceholder, _IngredientField, _IngredientInput (+13 more)

### Community 17 - "Community 17"
Cohesion: 0.09
Nodes (22): build, ClipRRect, Container, _EmptyRecommendationsCard, FeaturePlaceholder, _handleBack, _HeaderContextPill, Icon (+14 more)

### Community 18 - "Community 18"
Cohesion: 0.09
Nodes (21): build, _CategoryFilterPill, Container, _deleteItem, _EmptyFridgeCard, FeaturePlaceholder, FridgeScreen, _FridgeScreenState (+13 more)

### Community 19 - "Community 19"
Cohesion: 0.1
Nodes (19): _AuthForm, _AuthFormState, _AuthLogo, AuthScreen, _AuthScreenState, build, Center, _changeMode (+11 more)

### Community 20 - "Community 20"
Cohesion: 0.1
Nodes (19): build, clearQuery, clearRecentSearches, copyWith, ExploreController, ExploreState, _hasBadge, _normalize (+11 more)

### Community 21 - "Community 21"
Cohesion: 0.1
Nodes (18): AppNavBar, build, NavigationBar, addCredentials, addProxyCredentials, close, createHttpClient, Function (+10 more)

### Community 22 - "Community 22"
Cohesion: 0.11
Nodes (15): show, build, Divider, FeaturePlaceholder, Icon, Scaffold, SizedBox, build (+7 more)

### Community 23 - "Community 23"
Cohesion: 0.12
Nodes (15): AppTextField, build, Column, SizedBox, build, Container, DietBadge, build (+7 more)

### Community 24 - "Community 24"
Cohesion: 0.12
Nodes (15): findRecipeById, recipeMatchPercentage, scaledQuantity, main, createHttpClient, _FakeRecipeApi, Function, main (+7 more)

### Community 25 - "Community 25"
Cohesion: 0.11
Nodes (17): _AllIngredientsAvailablePill, build, _CardDietTag, ColoredBox, Container, CustomPaint, _DashedRRectBorderPainter, Icon (+9 more)

### Community 26 - "Community 26"
Cohesion: 0.12
Nodes (16): addCompletion, addRecipeNutrition, build, consumeForRecipe, deleteItem, FavoriteActions, FavoritesService, LocalCompletionsNotifier (+8 more)

### Community 27 - "Community 27"
Cohesion: 0.12
Nodes (16): AnimatedContainer, build, Column, dispose, FeaturePlaceholder, _goToPage, _next, _OnboardingPage (+8 more)

### Community 28 - "Community 28"
Cohesion: 0.12
Nodes (15): addItem, build, computePossibleRecipesCount, copyWith, dayOffset, formatFridgeQuantity, FridgeCategoryFilter, FridgeNotifier (+7 more)

### Community 29 - "Community 29"
Cohesion: 0.15
Nodes (13): fieldWithHint, main, ProviderScope, pumpAuthScreen, tapText, main, main, MaterialApp (+5 more)

### Community 30 - "Community 30"
Cohesion: 0.13
Nodes (14): addCredentials, addProxyCredentials, close, createHttpClient, Function, main, _MockHttpClient, _MockHttpClientRequest (+6 more)

### Community 31 - "Community 31"
Cohesion: 0.16
Nodes (13): CookingModeScreen, OnboardingScreen, ProductScreen, RecipeDetailsScreen, Scaffold, SplashScreen, main, package:recipemate/features/explore/explore_screen.dart (+5 more)

### Community 32 - "Community 32"
Cohesion: 0.13
Nodes (13): db, main, recipe, createHttpClient, Function, main, _MockHttpClient, _MockHttpClientRequest (+5 more)

### Community 33 - "Community 33"
Cohesion: 0.13
Nodes (14): build, _decrement, _FridgeEditSheetContent, _FridgeEditSheetContentState, Icon, _increment, initState, SafeArea (+6 more)

### Community 34 - "Community 34"
Cohesion: 0.13
Nodes (13): build, Center, _FavoritesMessage, FavoritesScreen, FeaturePlaceholder, Icon, Padding, RecipeCard (+5 more)

### Community 35 - "Community 35"
Cohesion: 0.15
Nodes (11): ThemeModeNotifier, Duration, build, main, NotificationService, RecipeMateApp, package:recipemate/core/providers/theme_provider.dart, package:recipemate/core/services/auth_service.dart (+3 more)

### Community 36 - "Community 36"
Cohesion: 0.16
Nodes (11): message, AuthService, _initializeGoogleIfNeeded, _isPopupCanceled, _rememberSession, GoogleSignInException, main, package:firebase_auth/firebase_auth.dart (+3 more)

### Community 37 - "Community 37"
Cohesion: 0.14
Nodes (11): copyWith, Recipe, RecipeIngredient, isAvailable, matches, normalizeName, singularize, main (+3 more)

### Community 38 - "Community 38"
Cohesion: 0.15
Nodes (12): build, _goToDone, _goToOnboarding, main, MaterialApp, PreviewApp, _PreviewAppState, _restart (+4 more)

### Community 39 - "Community 39"
Cohesion: 0.16
Nodes (9): formatTimer, stepTitle, main, main, main, package:recipemate/core/data/mock_data.dart, package:recipemate/core/models/recipe.dart, package:recipemate/core/utils/recipe_lookup.dart (+1 more)

### Community 40 - "Community 40"
Cohesion: 0.15
Nodes (12): build, ColoredBox, Container, Icon, Image, MemoryImage, NetworkImage, _placeholder (+4 more)

### Community 41 - "Community 41"
Cohesion: 0.17
Nodes (11): _compareResults, _computeDifficultyLabel, countPossibleRecipes, _dietMatchScore, _hasAllergyConflict, _hasExcludedIngredient, _ingredientsMatch, MatchingService (+3 more)

### Community 42 - "Community 42"
Cohesion: 0.2
Nodes (8): Recipe, normalize, _sorted, main, main, package:recipemate/core/models/fridge_item.dart, package:recipemate/core/models/ingredient.dart, package:recipemate/core/utils/ingredient_matcher.dart

### Community 43 - "Community 43"
Cohesion: 0.17
Nodes (11): build, CookingController, CookingState, copyWith, goToStep, nextStep, previousStep, resetTimer (+3 more)

### Community 44 - "Community 44"
Cohesion: 0.2
Nodes (9): dispose, ImgBBException, ImgBBService, toString, expectLater, _FakeClient, main, dart:convert (+1 more)

### Community 45 - "Community 45"
Cohesion: 0.2
Nodes (9): imageFile, main, expectLater, main, dart:typed_data, package:http/testing.dart, package:image_picker/image_picker.dart, package:recipemate/core/services/imgbb_service.dart (+1 more)

### Community 46 - "Community 46"
Cohesion: 0.2
Nodes (9): buildProductTestApp, Function, main, ProductScreen, ProviderScope, Scaffold, setPhoneViewport, SocketException (+1 more)

### Community 47 - "Community 47"
Cohesion: 0.2
Nodes (9): BarcodeCapture, buildScannerTestApp, main, ProviderScope, Scaffold, ScannerScreen, setPhoneViewport, package:mobile_scanner/mobile_scanner.dart (+1 more)

### Community 48 - "Community 48"
Cohesion: 0.2
Nodes (8): _AddToCollectionsDialog, _AddToCollectionsDialogState, AlertDialog, build, collection, main, RecipeCollection, package:recipemate/core/models/recipe_collection.dart

### Community 49 - "Community 49"
Cohesion: 0.2
Nodes (8): _FakeRecipeApi, main, main, package:recipemate/core/models/difficulty.dart, package:recipemate/features/cooking_mode/controllers/cooking_controller.dart, package:recipemate/features/cooking_mode/step_durations.dart, package:recipemate/features/explore/controllers/explore_controller.dart, package:recipemate/features/recipe_details/controllers/recipe_details_controller.dart

### Community 50 - "Community 50"
Cohesion: 0.2
Nodes (8): AppBar, build, Container, RecipeMateAppBar, RecipeMateLogo, SizedBox, findSvgAsset, package:flutter_svg/flutter_svg.dart

### Community 51 - "Community 51"
Cohesion: 0.2
Nodes (9): build, Container, fridge, _Leaf, logo, Positioned, salad, SizedBox (+1 more)

### Community 52 - "Community 52"
Cohesion: 0.2
Nodes (9): build, dispose, Function, initState, Scaffold, SizedBox, SplashScreen, _SplashScreenState (+1 more)

### Community 53 - "Community 53"
Cohesion: 0.2
Nodes (9): _inferCategory, _ingredientById, _mapMeal, _mapRecipe, Recipe, RecipeApi, RecipeApiException, toString (+1 more)

### Community 54 - "Community 54"
Cohesion: 0.22
Nodes (8): build, Column, Container, GeminiAntiWasteCard, Icon, Row, SafeArea, SizedBox

### Community 55 - "Community 55"
Cohesion: 0.22
Nodes (8): build, MatchDonut, _MatchDonutPainter, paint, Semantics, shouldRepaint, SizedBox, dart:math

### Community 56 - "Community 56"
Cohesion: 0.22
Nodes (8): build, _buildThumbnail, _CardActionButton, ClipRRect, Container, FridgeItemCard, Semantics, SizedBox

### Community 57 - "Community 57"
Cohesion: 0.22
Nodes (8): _checkboxTheme, CheckboxThemeData, IconThemeData, _radioTheme, RadioThemeData, _switchTheme, SwitchThemeData, ThemeData

### Community 58 - "Community 58"
Cohesion: 0.22
Nodes (7): AppBar, build, SecondaryAppBar, main, package:go_router/go_router.dart, package:recipemate/shared/widgets/recipemate_app_bar.dart, package:recipemate/shared/widgets/secondary_app_bar.dart

### Community 59 - "Community 59"
Cohesion: 0.25
Nodes (6): FavoritesService, _requireUid, StateError, main, package:recipemate/core/services/favorites_service.dart, package:recipemate/core/services/firestore_service.dart

### Community 60 - "Community 60"
Cohesion: 0.25
Nodes (7): build, Padding, Scaffold, _SectionLabel, SettingsScreen, _showMessage, SizedBox

### Community 61 - "Community 61"
Cohesion: 0.25
Nodes (7): _contentType, Exception, _extension, StorageService, uploadImage, _uploadRecipeToStorage, package:firebase_storage/firebase_storage.dart

### Community 62 - "Community 62"
Cohesion: 0.25
Nodes (7): build, changeServings, copyWith, RecipeDetailsController, RecipeDetailsState, toggleFavorite, toggleIngredient

### Community 63 - "Community 63"
Cohesion: 0.25
Nodes (7): buildTestApp, main, ProviderScope, Scaffold, setPhoneViewport, package:recipemate/features/fridge/fridge_screen.dart, package:recipemate/features/fridge/widgets/fridge_item_card.dart

### Community 64 - "Community 64"
Cohesion: 0.25
Nodes (7): build, Container, FavoriteButton, OutlineButtonWidget, PrimaryButton, SizedBox, TonalButton

### Community 65 - "Community 65"
Cohesion: 0.29
Nodes (4): FlutterAppDelegate, FlutterImplicitEngineDelegate, AppDelegate, UNUserNotificationCenterDelegate

### Community 66 - "Community 66"
Cohesion: 0.29
Nodes (6): _buildLocalDemoSuggestion, _buildPrompt, _decodeResponseBody, dispose, GeminiRecipeService, dart:io

### Community 67 - "Community 67"
Cohesion: 0.29
Nodes (6): _decodeResponseBody, _demoFallbackOrThrow, dispose, OpenFoodFactsService, ProductNotFoundException, toString

### Community 68 - "Community 68"
Cohesion: 0.33
Nodes (5): expectLater, main, package:recipemate/features/product/models/scanned_product.dart, package:recipemate/features/product/providers/product_provider.dart, package:recipemate/features/product/services/open_food_facts_service.dart

### Community 69 - "Community 69"
Cohesion: 0.29
Nodes (6): build, clearCategory, copyWith, HomeController, HomeState, selectCategory

### Community 70 - "Community 70"
Cohesion: 0.29
Nodes (6): build, Column, Container, FridgeStatsBanner, SizedBox, _StatColumn

### Community 71 - "Community 71"
Cohesion: 0.33
Nodes (5): main, MaterialApp, package:recipemate/shared/widgets/diet_badge.dart, package:recipemate/shared/widgets/feature_placeholder.dart, package:recipemate/shared/widgets/macro_ring.dart

### Community 72 - "Community 72"
Cohesion: 0.33
Nodes (5): fillStep, main, ProviderScope, package:recipemate/features/add_recipe/add_recipe_screen.dart, package:recipemate/shared/widgets/app_text_field.dart

### Community 73 - "Community 73"
Cohesion: 0.47
Nodes (4): wWinMain(), CreateAndAttachConsole(), GetCommandLineArguments(), Utf8FromUtf16()

### Community 74 - "Community 74"
Cohesion: 0.4
Nodes (4): copyWith, DateFormat, FridgeItem, package:intl/intl.dart

### Community 75 - "Community 75"
Cohesion: 0.4
Nodes (4): main, profile, UserProfile, package:recipemate/core/models/user_profile.dart

### Community 76 - "Community 76"
Cohesion: 0.4
Nodes (4): package:recipemate/features/fridge/providers/fridge_provider.dart, package:recipemate/features/recommendations/models/recipe_match_result.dart, package:recipemate/features/recommendations/services/gemini_recipe_service.dart, package:recipemate/features/recommendations/services/matching_service.dart

### Community 79 - "Community 79"
Cohesion: 0.5
Nodes (3): main, MaterialApp, package:recipemate/shared/widgets/match_bar.dart

### Community 80 - "Community 80"
Cohesion: 0.5
Nodes (3): ingredient, main, recipeIngredient

## Knowledge Gaps
- **997 isolated node(s):** `MainActivity`, `Intercept NOTIFY_DEBUGGER_ABOUT_RX_PAGES and touch the pages.`, `-registerWithRegistry`, `FlutterSceneDelegate`, `XCTestCase` (+992 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **9 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `package:flutter/material.dart` connect `Community 22` to `Community 0`, `Community 2`, `Community 3`, `Community 4`, `Community 6`, `Community 7`, `Community 8`, `Community 9`, `Community 11`, `Community 12`, `Community 13`, `Community 14`, `Community 15`, `Community 16`, `Community 17`, `Community 18`, `Community 19`, `Community 21`, `Community 23`, `Community 24`, `Community 25`, `Community 27`, `Community 29`, `Community 30`, `Community 31`, `Community 32`, `Community 33`, `Community 34`, `Community 35`, `Community 38`, `Community 40`, `Community 46`, `Community 47`, `Community 48`, `Community 50`, `Community 51`, `Community 52`, `Community 54`, `Community 55`, `Community 56`, `Community 57`, `Community 58`, `Community 60`, `Community 63`, `Community 64`, `Community 70`, `Community 71`, `Community 72`, `Community 79`?**
  _High betweenness centrality (0.178) - this node is a cross-community bridge._
- **Why does `package:flutter_riverpod/flutter_riverpod.dart` connect `Community 9` to `Community 0`, `Community 2`, `Community 3`, `Community 4`, `Community 5`, `Community 6`, `Community 7`, `Community 8`, `Community 11`, `Community 13`, `Community 14`, `Community 16`, `Community 17`, `Community 18`, `Community 19`, `Community 20`, `Community 21`, `Community 24`, `Community 26`, `Community 28`, `Community 29`, `Community 31`, `Community 32`, `Community 34`, `Community 35`, `Community 38`, `Community 43`, `Community 46`, `Community 47`, `Community 48`, `Community 49`, `Community 60`, `Community 62`, `Community 63`, `Community 68`, `Community 69`, `Community 72`, `Community 76`?**
  _High betweenness centrality (0.123) - this node is a cross-community bridge._
- **Why does `package:recipemate/core/models/recipe.dart` connect `Community 39` to `Community 1`, `Community 5`, `Community 6`, `Community 7`, `Community 8`, `Community 9`, `Community 11`, `Community 13`, `Community 14`, `Community 16`, `Community 17`, `Community 20`, `Community 24`, `Community 26`, `Community 28`, `Community 31`, `Community 32`, `Community 34`, `Community 40`, `Community 41`, `Community 42`, `Community 49`, `Community 53`?**
  _High betweenness centrality (0.083) - this node is a cross-community bridge._
- **What connects `MainActivity`, `Intercept NOTIFY_DEBUGGER_ABOUT_RX_PAGES and touch the pages.`, `-registerWithRegistry` to the rest of the system?**
  _997 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.04 - nodes in this community are weakly interconnected._
- **Should `Community 1` be split into smaller, more focused modules?**
  _Cohesion score 0.05 - nodes in this community are weakly interconnected._
- **Should `Community 2` be split into smaller, more focused modules?**
  _Cohesion score 0.05 - nodes in this community are weakly interconnected._