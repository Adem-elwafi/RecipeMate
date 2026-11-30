import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:recipemate/core/data/mock_data.dart';
import 'package:recipemate/core/data/recipe_database.dart';
import 'package:recipemate/core/models/fridge_item.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/models/reminder.dart';
import 'package:recipemate/core/models/user_profile.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/features/explore/controllers/explore_controller.dart';
import 'package:recipemate/features/home/controllers/home_controller.dart';
import 'package:recipemate/features/recommendations/models/recipe_match_result.dart';
import 'package:recipemate/features/recommendations/providers/recommendations_provider.dart';

/// Dashboard: greeting, daily macros, recipe of the day, suggestions and
/// anti-waste banner. Owned by Molka. Aligned with `04 · Accueil` of
/// `RecipeMate.html`.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCategory = ref.watch(homeControllerProvider).selectedCategory;
    final popular = ref.watch(popularRecipesProvider);
    final catalog = ref.watch(allCatalogRecipesProvider);
    final recommendations = ref.watch(recommendationsProvider);
    final expiringItems = ref.watch(expiringSoonItemsProvider);
    final profile =
        ref.watch(activeUserProfileProvider) ?? MockData.defaultUser;

    final rawName = (profile.displayName ?? profile.name).trim();
    final nameParts = rawName.isEmpty
        ? const <String>[]
        : rawName.split(RegExp(r'\s+'));
    final firstName = nameParts.isEmpty ? 'Chef' : nameParts.first;
    final initials = nameParts.isEmpty
        ? '?'
        : nameParts.take(2).map((part) => part[0].toUpperCase()).join();

    final recipeOfDay =
        recommendations.firstOrNull?.recipe ??
        catalog.firstOrNull ??
        MockData.recipes.first;
    final popularList = popular.isNotEmpty
        ? popular
        : catalog.take(4).toList(growable: false);

    final uid = ref.watch(currentUidProvider);
    final isFirebaseAvailable = ref.watch(firebaseAvailableProvider);
    final reminders = (uid != null && isFirebaseAvailable)
        ? (ref.watch(remindersProvider(uid)).valueOrNull ?? const <Reminder>[])
        : const <Reminder>[];

    final topPadding = math.max(56.0, MediaQuery.paddingOf(context).top + 12);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        padding: EdgeInsets.only(top: topPadding, bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _padded(
              _header(
                context,
                firstName,
                initials,
                reminders,
                isSignedIn: uid != null,
              ),
            ),
            const SizedBox(height: 26),
            _padded(_searchRow(context)),
            const SizedBox(height: 26),
            _categories(context, ref, selectedCategory),
            const SizedBox(height: 26),
            _padded(_recipeOfDayCard(context, ref, recipeOfDay)),
            const SizedBox(height: 26),
            _padded(_nutritionCard(context, ref, profile)),
            const SizedBox(height: 26),
            _recommendationsSection(context, recommendations.take(3).toList()),
            const SizedBox(height: 26),
            _popularSection(context, popularList),
            const SizedBox(height: 26),
            _padded(_antiWasteBanner(context, expiringItems)),
          ],
        ),
      ),
    );
  }

  Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: child,
  );

  Widget _header(
    BuildContext context,
    String firstName,
    String initials,
    List<Reminder> reminders, {
    required bool isSignedIn,
  }) {
    final colors = Theme.of(context).colorScheme;
    final hasPending = reminders.any((r) => r.status == ReminderStatus.pending);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bonjour, $firstName !',
                style: AppTextStyles.title.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  letterSpacing: -0.01 * 24,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Que voulez-vous cuisiner aujourd’hui ?',
                style: AppTextStyles.bodySecondary.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Rappels',
          child: Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => _showRemindersDialog(
                context,
                reminders,
                isSignedIn: isSignedIn,
              ),
              child: SizedBox(
                width: 46,
                height: 46,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 22,
                      color: colors.onSurface,
                    ),
                    if (hasPending)
                      Positioned(
                        top: 11,
                        right: 12,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: AppColors.orangeAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.surface, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Profil',
          child: GestureDetector(
            onTap: () => context.go('/profile'),
            child: Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.sage,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surface, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                initials,
                style: AppTextStyles.subtitle.copyWith(
                  fontSize: 16,
                  height: 1,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showRemindersDialog(
    BuildContext context,
    List<Reminder> reminders, {
    required bool isSignedIn,
  }) {
    final colors = Theme.of(context).colorScheme;
    final pending = reminders
        .where((r) => r.status == ReminderStatus.pending)
        .toList(growable: false);
    final itemsToShow = pending.isNotEmpty ? pending : reminders;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mes rappels'),
        content: !isSignedIn
            ? const Text('Connectez-vous pour consulter vos rappels.')
            : itemsToShow.isEmpty
            ? const Text('Aucun rappel à venir pour le moment.')
            : SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final reminder in itemsToShow.take(4))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          reminder.type == ReminderType.expiry
                              ? Icons.schedule_rounded
                              : Icons.restaurant_rounded,
                          color: colors.primary,
                        ),
                        title: Text(
                          reminder.title,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          DateFormat('dd/MM à HH:mm')
                              .format(reminder.scheduledAt),
                          style: AppTextStyles.caption.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
        actions: [
          // La maquette n'a plus de barre d'application sur l'accueil : les
          // paramètres restent accessibles depuis cette boîte de dialogue.
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.push('/settings');
            },
            child: const Text('Paramètres'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Fermer'),
          ),
          if (isSignedIn)
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.push('/reminders');
              },
              child: const Text('Tout gérer'),
            ),
        ],
      ),
    );
  }

  Widget _searchRow(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Material(
            color: colors.surface,
            elevation: 0,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => context.go('/explore'),
              child: Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.cardShadowSoft,
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      color: AppColors.greyIcon,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Rechercher recettes ou ingrédients…',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(
                          height: 1.25,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: 'Filtres',
          child: Material(
            color: colors.primary,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => context.go('/explore'),
              child: SizedBox(
                width: 54,
                height: 54,
                child: Icon(
                  Icons.tune_rounded,
                  size: 22,
                  color: colors.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _categories(
    BuildContext context,
    WidgetRef ref,
    String? selectedCategory,
  ) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: homeCategories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final label = homeCategories[index];
          final isSelected = selectedCategory == label;
          return Material(
            color: isSelected ? colors.primary : colors.surface,
            shape: StadiumBorder(
              side: BorderSide(
                color: isSelected ? colors.primary : AppColors.chipBorder,
              ),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () {
                ref.read(homeControllerProvider.notifier).selectCategory(label);
                ref.read(exploreControllerProvider.notifier).setCategory(label);
                context.go('/explore');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text(
                    label,
                    style: AppTextStyles.buttonSmall.copyWith(
                      color: isSelected ? colors.onPrimary : colors.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context,
    String title, {
    required String action,
    required VoidCallback onAction,
    String? subtitle,
    IconData? icon,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: AppTextStyles.subtitle.copyWith(
                          fontSize: 19,
                          height: 1.3,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: 8),
                      Icon(icon, size: 18, color: colors.primary),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          InkWell(
            onTap: onAction,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 24),
              child: Text(
                action,
                style: AppTextStyles.buttonSmall.copyWith(
                  color: AppColors.tonalText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recipeOfDayCard(BuildContext context, WidgetRef ref, Recipe recipe) {
    final isFavorite = ref.watch(favoriteIdsSetProvider).contains(recipe.id);

    return GestureDetector(
      onTap: () => context.push('/recipe/${recipe.id}'),
      child: Container(
        height: 300,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.18),
              blurRadius: 34,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _recipeImage(recipe.imageUrl),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.3, 1],
                  colors: [
                    AppColors.darkBackground.withValues(alpha: 0),
                    AppColors.darkBackground.withValues(alpha: 0.82),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Recette du jour',
                  style: AppTextStyles.badge.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1,
                    color: AppColors.tonalText,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 14,
              top: 14,
              child: _FavoriteButton(
                size: 44,
                iconSize: 22,
                isFavorite: isFavorite,
                onTap: () => unawaited(
                  ref.read(favoriteActionsProvider).toggleFavorite(recipe.id),
                ),
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DefaultTextStyle(
                    style: AppTextStyles.captionMedium.copyWith(
                      color: AppColors.cream,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _heroStat(
                                  Icons.schedule_rounded,
                                  recipe.formattedTotalTime,
                                ),
                                const SizedBox(width: 12),
                                _heroStat(
                                  Icons.local_fire_department_outlined,
                                  '${recipe.calories} kcal',
                                ),
                                const SizedBox(width: 12),
                                _heroStat(
                                  Icons.star_rounded,
                                  _rating(recipe.rating),
                                  iconColor: AppColors.orangeAccent,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => context.push('/recipe/${recipe.id}'),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Voir la recette',
                                maxLines: 1,
                                softWrap: false,
                                style: AppTextStyles.buttonSmall.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(IconData icon, String text, {Color? iconColor}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: iconColor ?? AppColors.cream),
        const SizedBox(width: 5),
        Text(text, maxLines: 1, softWrap: false),
      ],
    );
  }

  Widget _nutritionCard(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) {
    final colors = Theme.of(context).colorScheme;
    final nutrition = ref.watch(todayNutritionProvider);
    final calorieGoal = profile.calorieGoal ?? 2100;
    final proteinGoal = profile.proteinGoal ?? 135;
    final carbsGoal = profile.carbsGoal ?? 210;
    final fatGoal = profile.fatGoal ?? 65;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadowSoft,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ma nutrition du jour',
                  style: AppTextStyles.subtitle.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: () => context.go('/profile'),
                child: Text(
                  'Objectifs',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.tonalText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _CalorieRing(
                current: nutrition.calories.round(),
                target: calorieGoal,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    _macroRow(
                      context,
                      'Protéines',
                      nutrition.proteinGrams,
                      proteinGoal,
                      AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    _macroRow(
                      context,
                      'Glucides',
                      nutrition.carbsGrams,
                      carbsGoal,
                      AppColors.orangeAccent,
                    ),
                    const SizedBox(height: 12),
                    _macroRow(
                      context,
                      'Lipides',
                      nutrition.fatGrams,
                      fatGoal,
                      AppColors.sage,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroRow(
    BuildContext context,
    String label,
    double current,
    num target,
    Color color,
  ) {
    final colors = Theme.of(context).colorScheme;
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    final small = AppTextStyles.caption.copyWith(fontSize: 12, height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: small.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const Spacer(),
            Text(
              '${current.toInt()} / ${target.toInt()} g',
              style: small.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 7,
            backgroundColor: AppColors.dividerLight,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _recommendationsSection(
    BuildContext context,
    List<RecipeMatchResult> matches,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          context,
          'Recommandé pour vous',
          subtitle: 'Selon les ingrédients de votre frigo.',
          action: 'Tout voir',
          onAction: () => context.go('/recommendations'),
          icon: Icons.auto_awesome_rounded,
        ),
        if (matches.isNotEmpty) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 244,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              itemCount: matches.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final match = matches[index];
                return _RecommendationTile(
                  match: match,
                  onTap: () => context.push('/recipe/${match.recipe.id}'),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _popularSection(BuildContext context, List<Recipe> recipes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          context,
          'Recettes populaires',
          action: 'Tout voir',
          onAction: () => context.go('/explore'),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 270,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            itemCount: recipes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final recipe = recipes[index];
              return _PopularCard(
                recipe: recipe,
                onTap: () => context.push('/recipe/${recipe.id}'),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _antiWasteBanner(
    BuildContext context,
    List<FridgeItem> expiringItems,
  ) {
    final hasExpiring = expiringItems.isNotEmpty;
    final names = expiringItems
        .map((item) => item.ingredient.name)
        .take(3)
        .toList(growable: false);
    final namesText = names.isEmpty
        ? ''
        : '${names.first}${names.skip(1).map((n) => ', ${n.toLowerCase()}').join()}';
    final title = hasExpiring
        ? '${expiringItems.length} ingrédient${expiringItems.length > 1 ? 's' : ''} '
              'expire${expiringItems.length > 1 ? 'nt' : ''} bientôt'
        : 'Votre frigo est bien géré';
    final subtitle = hasExpiring
        ? '$namesText — cuisinez-les d’abord.'
        : 'Aucun ingrédient n’expire dans les 3 prochains jours.';

    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.go('/fridge'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.cream.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.kitchen_outlined,
                  color: AppColors.softGreen,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.subtitle.copyWith(
                        fontSize: 16,
                        height: 1.3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.softGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _recipeImage(String url) {
  return Image.network(
    url,
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    errorBuilder: (_, __, ___) => const ColoredBox(
      color: AppColors.softGreen,
      child: Center(
        child: Icon(
          Icons.restaurant_rounded,
          size: 46,
          color: AppColors.primary,
        ),
      ),
    ),
  );
}

String _rating(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _number(int value) => NumberFormat.decimalPattern('fr_FR').format(value);

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({
    required this.size,
    required this.iconSize,
    required this.isFavorite,
    required this.onTap,
  });

  final double size;
  final double iconSize;
  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: iconSize,
              color: isFavorite
                  ? AppColors.favoriteOrangeDeep
                  : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CalorieRing extends StatelessWidget {
  const _CalorieRing({required this.current, required this.target});

  final int current;
  final int target;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const SizedBox(
            width: 112,
            height: 112,
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 12,
              color: AppColors.trackMuted,
            ),
          ),
          SizedBox(
            width: 112,
            height: 112,
            child: CircularProgressIndicator(
              value: fraction,
              strokeWidth: 12,
              color: colors.primary,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _number(current),
                style: AppTextStyles.title.copyWith(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: colors.onSurface,
                ),
              ),
              Text(
                '/ ${_number(target)} kcal',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  height: 1.3,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  const _RecommendationTile({required this.match, required this.onTap});

  final RecipeMatchResult match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final recipe = match.recipe;
    final missing = match.missingIngredients;
    final missingText = missing.isEmpty
        ? 'Tous les ingrédients sont là'
        : missing.length == 1
        ? 'Manque : ${missing.first}'
        : 'Manque : ${missing.length} ingr.';

    return Container(
      width: 236,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _recipeImage(recipe.imageUrl),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        height: 28,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          '${match.matchPercentage}% match',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1,
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.subtitle.copyWith(
                        fontSize: 15,
                        height: 1.3,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: (match.matchPercentage / 100.0).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: AppColors.softGreen,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            missingText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: missing.isEmpty
                                  ? colors.primary
                                  : AppColors.orangeText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          recipe.formattedTotalTime,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopularCard extends StatelessWidget {
  const _PopularCard({required this.recipe, required this.onTap});

  final Recipe recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        width: 160,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                width: 160,
                height: 180,
                child: _recipeImage(recipe.imageUrl),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: AppColors.orangeAccent,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${_rating(recipe.rating)} · ${recipe.calories} kcal',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
