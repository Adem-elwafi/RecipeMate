import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recipemate/core/models/difficulty.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/features/explore/controllers/explore_controller.dart';

const dietFilters = <String>[
  'Végétarien',
  'Vegan',
  'Sans gluten',
  'Sans lactose',
  'Keto',
  'Riche en protéines',
];

const popularSearches = <String>[
  'Petit-déjeuner protéiné',
  'Recettes 15 min',
  'Couscous léger',
  'Batch cooking',
];

const sortLabels = <RecipeSortOption, String>{
  RecipeSortOption.relevance: 'Pertinence',
  RecipeSortOption.popularity: 'Popularité',
  RecipeSortOption.prepTime: 'Temps de préparation',
  RecipeSortOption.calories: 'Calories',
};

/// Search, filters, sorting and empty states. Owned by Molka. Aligned with
/// `05 · Explorer & recherche` and `05 · Explorer – aucun résultat` of
/// `RecipeMate.html`.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  bool _advancedOpen = true;
  int _servings = 2;

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(exploreControllerProvider).query;
    _searchController.addListener(() {
      final query = _searchController.text;
      if (ref.read(exploreControllerProvider).query != query) {
        ref.read(exploreControllerProvider.notifier).setQuery(query);
      }
      // Met à jour le bouton « effacer ».
      if (mounted) setState(() {});
    });
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final filters = ref.watch(exploreControllerProvider);
    final results = ref.watch(searchRecipesProvider);
    final suggestions = ref.watch(searchSuggestionsProvider);
    final controller = ref.read(exploreControllerProvider.notifier);
    final hasQuery = filters.query.trim().isNotEmpty;
    final recipes = ref.watch(filteredRecipesProvider);
    final favoriteIds = ref.watch(favoriteIdsSetProvider);
    final topPadding = math.max(56.0, MediaQuery.paddingOf(context).top + 12);

    final isLoading = results.isLoading && recipes.isEmpty;
    final hasError = results.hasError && recipes.isEmpty;
    final isEmptyResult =
        hasQuery && !isLoading && !hasError && recipes.isEmpty;

    final title = Text(
      'Explorer',
      style: AppTextStyles.titleLarge.copyWith(
        letterSpacing: 0,
        color: colors.onSurface,
      ),
    );

    if (isEmptyResult) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, topPadding, 20, 24),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 18),
                    _searchField(context, controller, hasClearButton: false),
                    const SizedBox(height: 18),
                    _activeFilterPills(context, filters, controller),
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(40, 0, 40, 24),
                child: _emptyState(context, filters.query, controller),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, topPadding, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title,
            const SizedBox(height: 20),
            _searchField(context, controller),
            if (hasQuery && suggestions.isNotEmpty) ...[
              const SizedBox(height: 8),
              _suggestions(context, suggestions, filters.query, controller),
            ],
            const SizedBox(height: 20),
            _recentAndPopular(context, filters.recentSearches, controller),
            if (filters.category != null) ...[
              const SizedBox(height: 20),
              _activeCategory(context, filters.category!, controller),
            ],
            const SizedBox(height: 20),
            _dietFilters(context, filters.selectedDiets, controller),
            const SizedBox(height: 20),
            _advancedFilters(context, filters, controller),
            const SizedBox(height: 20),
            if (hasQuery) ...[
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (hasError)
                Text(
                  'Erreur de connexion à TheMealDB API.',
                  style: AppTextStyles.bodySecondary.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                )
              else ...[
                _resultsHeader(
                  context,
                  recipes.length,
                  filters.sort,
                  controller,
                ),
                const SizedBox(height: 20),
                _resultsGrid(context, recipes, favoriteIds),
              ],
            ] else
              _searchPrompt(context),
          ],
        ),
      ),
    );
  }

  Widget _searchPrompt(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'Recherchez une recette par son nom ou par un ingrédient pour afficher les résultats.',
        style: AppTextStyles.bodySecondary.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _searchField(
    BuildContext context,
    ExploreController controller, {
    bool hasClearButton = true,
  }) {
    final colors = Theme.of(context).colorScheme;
    final focused = _searchFocus.hasFocus;
    final showClear = hasClearButton && _searchController.text.isNotEmpty;
    return Container(
      height: 54,
      padding: EdgeInsets.fromLTRB(16, 0, showClear ? 8 : 16, 0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: focused ? colors.primary : AppColors.chipBorder,
          width: focused ? 1.5 : 1,
        ),
        boxShadow: focused
            ? const [BoxShadow(color: AppColors.softGreen, spreadRadius: 4)]
            : null,
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 20,
            color: focused ? colors.primary : AppColors.greyIcon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              textInputAction: TextInputAction.search,
              style: AppTextStyles.body.copyWith(color: colors.onSurface),
              cursorColor: colors.primary,
              onSubmitted: (value) {
                controller.rememberSearch(value);
                FocusScope.of(context).unfocus();
              },
              decoration: InputDecoration(
                hintText: 'Rechercher une recette, un ingrédient...',
                hintStyle: AppTextStyles.body.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                filled: false,
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (showClear)
            Tooltip(
              message: 'Effacer',
              child: Material(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    _searchController.clear();
                    controller.clearQuery();
                  },
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _suggestions(
    BuildContext context,
    List<SearchSuggestion> suggestions,
    String query,
    ExploreController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    final prefixLength = query.trim().length;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          for (final suggestion in suggestions)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                controller.rememberSearch(suggestion.label);
                if (suggestion.recipeId != null) {
                  context.push('/recipe/${suggestion.recipeId}');
                } else {
                  _searchController.text = suggestion.label;
                  controller.setQuery(suggestion.label);
                  FocusScope.of(context).unfocus();
                }
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _suggestionThumb(suggestion),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _highlighted(
                          context,
                          suggestion.label,
                          math.min(prefixLength, suggestion.label.length),
                        ),
                      ),
                      Text(
                        suggestion.type,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _suggestionThumb(SearchSuggestion suggestion) {
    final url = suggestion.imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 30,
        height: 30,
        child: url == null
            ? const ColoredBox(
                color: AppColors.softGreen,
                child: Icon(
                  Icons.grass_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              )
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: AppColors.softGreen),
              ),
      ),
    );
  }

  Widget _highlighted(BuildContext context, String label, int prefixLength) {
    final colors = Theme.of(context).colorScheme;
    final base = AppTextStyles.body.copyWith(color: colors.onSurface);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: label.substring(0, prefixLength),
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: label.substring(prefixLength), style: base),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _blockTitle(BuildContext context, String text) {
    final colors = Theme.of(context).colorScheme;
    return Text(
      text,
      style: AppTextStyles.buttonSmall.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: colors.onSurface,
      ),
    );
  }

  Widget _recentAndPopular(
    BuildContext context,
    List<String> searches,
    ExploreController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (searches.isNotEmpty) ...[
          Row(
            children: [
              Expanded(child: _blockTitle(context, 'Recherches récentes')),
              InkWell(
                onTap: controller.clearRecentSearches,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 32),
                  child: Center(
                    child: Text(
                      'Effacer',
                      style: AppTextStyles.buttonSmall.copyWith(
                        fontSize: 13,
                        color: AppColors.tonalText,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final term in searches)
                Container(
                  height: 36,
                  padding: const EdgeInsets.only(left: 12, right: 6),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.chipBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () {
                          _searchController.text = term;
                          controller.setQuery(term);
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: AppColors.greyIcon,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              term,
                              style: AppTextStyles.caption.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => controller.removeRecentSearch(term),
                        child: const SizedBox(
                          width: 28,
                          height: 28,
                          child: Icon(
                            Icons.close_rounded,
                            size: 12,
                            color: AppColors.greyIcon,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        _blockTitle(context, 'Recherches populaires'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final term in popularSearches)
              Material(
                color: AppColors.softGreen,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    _searchController.text = term;
                    controller
                      ..setQuery(term)
                      ..rememberSearch(term);
                  },
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.trending_up_rounded,
                          size: 14,
                          color: AppColors.tonalText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          term,
                          style: AppTextStyles.buttonSmall.copyWith(
                            fontSize: 13,
                            color: AppColors.tonalText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _activeCategory(
    BuildContext context,
    String category,
    ExploreController controller,
  ) {
    return Align(
      alignment: Alignment.centerLeft,
      child: _filterPill(context, category, () => controller.setCategory(null)),
    );
  }

  Widget _filterPill(BuildContext context, String label, VoidCallback onTap) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.primary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.buttonSmall.copyWith(
              fontSize: 13,
              color: colors.onPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _activeFilterPills(
    BuildContext context,
    ExploreState filters,
    ExploreController controller,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (filters.category != null)
          _filterPill(
            context,
            filters.category!,
            () => controller.setCategory(null),
          ),
        for (final diet in filters.selectedDiets)
          _filterPill(context, diet, () => controller.toggleDiet(diet)),
        if (filters.maxPrepMinutes != null)
          _filterPill(
            context,
            '< ${filters.maxPrepMinutes} min',
            () => controller.setMaxPrepMinutes(null),
          ),
        if (filters.difficulty != null)
          _filterPill(
            context,
            filters.difficulty!.label,
            () => controller.setDifficulty(null),
          ),
        if (filters.maxCalories < 1000)
          _filterPill(
            context,
            '≤ ${filters.maxCalories} kcal',
            () => controller.setMaxCalories(1000),
          ),
      ],
    );
  }

  Widget _dietFilters(
    BuildContext context,
    Set<String> selected,
    ExploreController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _blockTitle(context, 'Régimes'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final diet in dietFilters)
              Material(
                color: selected.contains(diet)
                    ? colors.primary
                    : colors.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected.contains(diet)
                        ? colors.primary
                        : AppColors.chipBorder,
                  ),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => controller.toggleDiet(diet),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Text(
                      diet,
                      style: AppTextStyles.buttonSmall.copyWith(
                        fontSize: 13,
                        color: selected.contains(diet)
                            ? colors.onPrimary
                            : colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _advancedFilters(
    BuildContext context,
    ExploreState filters,
    ExploreController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    final label = AppTextStyles.buttonSmall.copyWith(
      fontSize: 13,
      color: colors.onSurface,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _advancedOpen = !_advancedOpen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filtres avancés',
                      style: AppTextStyles.subtitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    _advancedOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: colors.onSurface,
                  ),
                ],
              ),
            ),
          ),
          if (_advancedOpen) ...[
            const SizedBox(height: 16),
            Text('Temps de préparation', style: label),
            const SizedBox(height: 8),
            _prepSegments(context, filters, controller),
            const SizedBox(height: 16),
            Text('Difficulté', style: label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final difficulty in Difficulty.values)
                  _DifficultyFilterChip(
                    label: difficulty.label,
                    isSelected: filters.difficulty == difficulty,
                    onTap: () => controller.setDifficulty(
                      filters.difficulty == difficulty ? null : difficulty,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text('Calories max', style: label)),
                Text(
                  '${filters.maxCalories} kcal',
                  style: label.copyWith(color: AppColors.tonalText),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                activeTrackColor: colors.primary,
                inactiveTrackColor: AppColors.trackMuted,
                thumbColor: colors.primary,
                overlayColor: colors.primary.withValues(alpha: 0.12),
                tickMarkShape: SliderTickMarkShape.noTickMark,
              ),
              child: Slider(
                value: filters.maxCalories.toDouble(),
                min: 200,
                max: 1000,
                divisions: 16,
                onChanged: (value) => controller.setMaxCalories(value.round()),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text('Portions', style: label)),
                _servingsStepper(context),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _prepSegments(
    BuildContext context,
    ExploreState filters,
    ExploreController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    const options = <int?, String>{
      15: '< 15 min',
      30: '< 30 min',
      45: '< 45 min',
      null: 'Tous',
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final entry in options.entries) ...[
            if (entry.key != 15) const SizedBox(width: 6),
            Expanded(
              child: GestureDetector(
                onTap: () => controller.setMaxPrepMinutes(entry.key),
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: filters.maxPrepMinutes == entry.key
                        ? colors.surface
                        : null,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: filters.maxPrepMinutes == entry.key
                        ? [
                            BoxShadow(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.12,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    entry.value,
                    maxLines: 1,
                    style: AppTextStyles.buttonSmall.copyWith(
                      fontSize: 13,
                      color: filters.maxPrepMinutes == entry.key
                          ? AppColors.tonalText
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _servingsStepper(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget button({
      required String tooltip,
      required IconData icon,
      required Color background,
      required Color foreground,
      required VoidCallback onTap,
    }) {
      return Tooltip(
        message: tooltip,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: SizedBox(
              width: 36,
              height: 36,
              child: Icon(icon, size: 18, color: foreground),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            tooltip: 'Moins de portions',
            icon: Icons.remove_rounded,
            background: colors.surface,
            foreground: colors.onSurface,
            onTap: () =>
                setState(() => _servings = (_servings - 1).clamp(1, 12)),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 28,
            child: Text(
              '$_servings',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 6),
          button(
            tooltip: 'Plus de portions',
            icon: Icons.add_rounded,
            background: colors.primary,
            foreground: colors.onPrimary,
            onTap: () =>
                setState(() => _servings = (_servings + 1).clamp(1, 12)),
          ),
        ],
      ),
    );
  }

  Widget _resultsHeader(
    BuildContext context,
    int count,
    RecipeSortOption sort,
    ExploreController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text.rich(
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            TextSpan(
              children: [
                TextSpan(
                  text: '$count recettes',
                  style: AppTextStyles.bodySecondary.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                TextSpan(
                  text: ' trouvées',
                  style: AppTextStyles.bodySecondary.copyWith(
                    fontSize: 14,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Trier',
          style: AppTextStyles.caption.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(width: 6),
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.chipBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<RecipeSortOption>(
              value: sort,
              isDense: true,
              borderRadius: BorderRadius.circular(12),
              dropdownColor: colors.surface,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: colors.onSurface,
              ),
              style: AppTextStyles.buttonSmall.copyWith(
                fontSize: 13,
                color: colors.onSurface,
              ),
              selectedItemBuilder: (context) => [
                for (final entry in sortLabels.entries)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: entry.key == sort
                        ? Text(entry.value)
                        : const SizedBox.shrink(),
                  ),
              ],
              onChanged: (value) {
                if (value != null) controller.setSort(value);
              },
              items: [
                for (final entry in sortLabels.entries)
                  DropdownMenuItem<RecipeSortOption>(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _resultsGrid(
    BuildContext context,
    List<Recipe> results,
    Set<String> favoriteIds,
  ) {
    Widget cardFor(Recipe recipe) => _GridCard(
      recipe: recipe,
      isFavorite: favoriteIds.contains(recipe.id),
      onFavoriteToggle: () => unawaited(
        ref.read(favoriteActionsProvider).toggleFavorite(recipe.id),
      ),
      onTap: () => context.push('/recipe/${recipe.id}'),
    );

    return Column(
      children: [
        for (var i = 0; i < results.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cardFor(results[i])),
                const SizedBox(width: 14),
                Expanded(
                  child: i + 1 < results.length
                      ? cardFor(results[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _emptyState(
    BuildContext context,
    String query,
    ExploreController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.softGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const Icon(
                Icons.soup_kitchen_outlined,
                size: 78,
                color: AppColors.primary,
              ),
              Positioned(
                right: 12,
                bottom: 14,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.search_off_rounded,
                    size: 22,
                    color: AppColors.favoriteOrangeDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Aucune recette trouvée',
          textAlign: TextAlign.center,
          style: AppTextStyles.title.copyWith(
            fontSize: 20,
            height: 1.3,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Aucune recette ne correspond à « $query » avec ces filtres. '
          "Essayez d'en retirer un.",
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySecondary.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            controller.reset();
            _searchController.clear();
          },
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: AppTextStyles.button,
          ),
          child: const Text('Réinitialiser les filtres'),
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => context.go('/recommendations'),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: AppColors.tonalText,
                ),
                const SizedBox(width: 6),
                Text(
                  "Générer une recette avec l'IA",
                  style: AppTextStyles.buttonSmall.copyWith(
                    color: AppColors.tonalText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DifficultyFilterChip extends StatelessWidget {
  const _DifficultyFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: isSelected ? colors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: isSelected
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.chipBorder),
                ),
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? colors.onPrimary : colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _GridCard extends StatelessWidget {
  const _GridCard({
    required this.recipe,
    required this.isFavorite,
    required this.onFavoriteToggle,
    required this.onTap,
  });

  final Recipe recipe;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 124,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  recipe.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: AppColors.softGreen),
                ),
                if (recipe.dietBadges.isNotEmpty)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        recipe.dietBadges.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.badge.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          height: 1,
                          color: AppColors.tonalText,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: Tooltip(
                    message: isFavorite
                        ? 'Retirer des favoris'
                        : 'Ajouter aux favoris',
                    child: Material(
                      color: colors.surface.withValues(alpha: 0.94),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onFavoriteToggle,
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 18,
                            color: isFavorite
                                ? AppColors.favoriteOrangeDeep
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.subtitle.copyWith(
                        fontSize: 14,
                        height: 1.3,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${recipe.formattedTotalTime}   ${recipe.calories} kcal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
