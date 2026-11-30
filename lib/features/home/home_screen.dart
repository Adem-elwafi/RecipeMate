import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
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
import 'package:recipemate/shared/widgets/match_bar.dart';
import 'package:recipemate/shared/widgets/recipemate_app_bar.dart';

/// Dashboard: greeting, daily macros, recipe of the day, suggestions and
/// anti-waste banner. Owned by Molka.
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
    final firstName = rawName.isEmpty
        ? 'Chef'
        : rawName.split(RegExp(r'\s+')).first;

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

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const RecipeMateAppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(context, firstName, reminders, isSignedIn: uid != null),
              const SizedBox(height: 18),
              _searchBar(context),
              const SizedBox(height: 14),
              _categories(context, ref, selectedCategory),
              const SizedBox(height: 26),
              _sectionHeader(context, 'Recette du jour'),
              const SizedBox(height: 12),
              _recipeOfDayCard(context, ref, recipeOfDay),
              const SizedBox(height: 26),
              _sectionHeader(
                context,
                'Ma nutrition du jour',
                action: 'Objectifs',
                onAction: () => context.go('/profile'),
              ),
              const SizedBox(height: 12),
              _nutritionCard(context, ref, profile),
              const SizedBox(height: 26),
              _sectionHeader(
                context,
                'Recommandé pour vous',
                subtitle: 'Selon les ingrédients de votre frigo.',
                action: 'Tout voir',
                onAction: () => context.go('/recommendations'),
                icon: Icons.auto_awesome_rounded,
              ),
              const SizedBox(height: 12),
              _recommendations(context, recommendations.take(3).toList()),
              const SizedBox(height: 26),
              _sectionHeader(
                context,
                'Recettes populaires',
                action: 'Tout voir',
                onAction: () => context.go('/explore'),
              ),
              const SizedBox(height: 12),
              _popular(context, popularList),
              const SizedBox(height: 26),
              _antiWasteBanner(context, expiringItems),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    String firstName,
    List<Reminder> reminders, {
    required bool isSignedIn,
  }) {
    final colors = Theme.of(context).colorScheme;
    final initials = firstName.isEmpty ? '?' : firstName[0].toUpperCase();
    final pendingReminders = reminders
        .where((r) => r.status == ReminderStatus.pending)
        .toList(growable: false);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bonjour, $firstName !',
                style: AppTextStyles.titleLarge.copyWith(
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
        Stack(
          children: [
            IconButton(
              tooltip: 'Rappels',
              onPressed: () => _showRemindersDialog(
                context,
                reminders,
                isSignedIn: isSignedIn,
              ),
              icon: Icon(
                Icons.notifications_none_rounded,
                color: colors.onSurface,
              ),
              style: IconButton.styleFrom(backgroundColor: colors.surface),
            ),
            if (pendingReminders.isNotEmpty)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.orangeAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: CircleAvatar(
            backgroundColor: AppColors.softGreen,
            foregroundColor: AppColors.tonalGreenText,
            child: Text(
              initials,
              style: AppTextStyles.captionMedium.copyWith(
                color: AppColors.tonalGreenText,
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

  Widget _searchBar(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => context.go('/explore'),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.search_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Rechercher recettes ou ingrédients…',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
            Icon(Icons.tune_rounded, color: colors.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _categories(
    BuildContext context,
    WidgetRef ref,
    String? selectedCategory,
  ) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: homeCategories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final label = homeCategories[index];
          final isSelected = selectedCategory == label;
          return ChoiceChip(
            label: Text(
              label,
              style: AppTextStyles.captionMedium.copyWith(
                fontSize: 12,
                color: isSelected
                    ? AppColors.tonalGreenText
                    : colors.onSurfaceVariant,
              ),
            ),
            selected: isSelected,
            showCheckmark: false,
            backgroundColor: colors.surface,
            selectedColor: AppColors.softGreen,
            side: BorderSide(
              color: isSelected ? AppColors.sage : colors.outlineVariant,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            visualDensity: VisualDensity.compact,
            onSelected: (_) {
              ref.read(homeControllerProvider.notifier).selectCategory(label);
              ref.read(exploreControllerProvider.notifier).setCategory(label);
              context.go('/explore');
            },
          );
        },
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    String title, {
    String? subtitle,
    String? action,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: AppTextStyles.sectionHeader.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 6),
                    Icon(icon, size: 18, color: colors.primary),
                  ],
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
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
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action,
              style: AppTextStyles.captionMedium.copyWith(
                color: colors.primary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _recipeOfDayCard(BuildContext context, WidgetRef ref, Recipe recipe) {
    final colors = Theme.of(context).colorScheme;
    final isFavorite = ref.watch(favoriteIdsSetProvider).contains(recipe.id);

    return Container(
      decoration: _cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: Image.network(
                    recipe.imageUrl,
                    fit: BoxFit.cover,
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
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  height: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Recette du jour',
                    style: AppTextStyles.badge.copyWith(
                      fontSize: 11,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => unawaited(
                      ref
                          .read(favoriteActionsProvider)
                          .toggleFavorite(recipe.id),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: isFavorite
                            ? AppColors.error
                            : AppColors.greyIcon,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  style: AppTextStyles.subtitle.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      recipe.formattedTotalTime,
                      style: AppTextStyles.caption.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      Icons.local_fire_department_outlined,
                      size: 15,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${recipe.calories} kcal',
                      style: AppTextStyles.caption.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: AppColors.orangeAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _rating(recipe.rating),
                      style: AppTextStyles.captionMedium.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (isFavorite)
                  Text(
                    'Dans vos favoris',
                    style: AppTextStyles.caption.copyWith(
                      color: colors.primary,
                    ),
                  ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/recipe/${recipe.id}'),
                    child: Text(
                      'Voir la recette',
                      style: AppTextStyles.captionMedium.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(context),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      'g',
                      AppColors.macroProtein,
                    ),
                    const SizedBox(height: 12),
                    _macroRow(
                      context,
                      'Glucides',
                      nutrition.carbsGrams,
                      carbsGoal,
                      'g',
                      AppColors.macroCarbs,
                    ),
                    const SizedBox(height: 12),
                    _macroRow(
                      context,
                      'Lipides',
                      nutrition.fatGrams,
                      fatGoal,
                      'g',
                      AppColors.macroFat,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Statistiques du jour — ${_number(nutrition.calories.round())} kcal '
            '· ${_number(nutrition.proteinGrams.round())} g de protéines '
            '· ${_number(nutrition.carbsGrams.round())} g de glucides '
            '· ${_number(nutrition.fatGrams.round())} g de lipides '
            '· ${_number(nutrition.completedRecipes)} repas terminés',
            style: AppTextStyles.caption.copyWith(
              fontSize: 11,
              color: colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Valeurs indicatives — RecipeMate n’est pas un outil médical.',
            style: AppTextStyles.caption.copyWith(
              fontSize: 11,
              color: colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _macroRow(
    BuildContext context,
    String label,
    double current,
    double target,
    String unit,
    Color color,
  ) {
    final colors = Theme.of(context).colorScheme;
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: AppTextStyles.captionMedium.copyWith(
                color: colors.onSurface,
              ),
            ),
            const Spacer(),
            Text(
              '${current.toInt()} / ${target.toInt()} $unit',
              style: AppTextStyles.caption.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 8,
            backgroundColor: AppColors.softGreen,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _recommendations(
    BuildContext context,
    List<RecipeMatchResult> matches,
  ) {
    if (matches.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 216,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: matches.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final match = matches[index];
          return _RecommendationTile(
            match: match,
            onTap: () => context.push('/recipe/${match.recipe.id}'),
          );
        },
      ),
    );
  }

  Widget _popular(BuildContext context, List<Recipe> recipes) {
    return SizedBox(
      height: 230,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: recipes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final recipe = recipes[index];
          return SizedBox(
            width: 200,
            child: _PopularCard(
              recipe: recipe,
              onTap: () => context.push('/recipe/${recipe.id}'),
            ),
          );
        },
      ),
    );
  }

  Widget _antiWasteBanner(
    BuildContext context,
    List<FridgeItem> expiringItems,
  ) {
    final hasExpiring = expiringItems.isNotEmpty;
    final names = expiringItems
        .map((item) => item.ingredient.name.toLowerCase())
        .take(3)
        .join(', ');
    final title = hasExpiring
        ? '${expiringItems.length} ingrédient${expiringItems.length > 1 ? 's' : ''} '
              'expire${expiringItems.length > 1 ? 'nt' : ''} bientôt'
        : 'Votre frigo est bien géré';
    final subtitle = hasExpiring
        ? '$names — cuisinez-les d’abord.'
        : 'Aucun ingrédient n’expire dans les 3 prochains jours.';

    return InkWell(
      onTap: () => context.go('/fridge'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.kitchen_outlined,
                color: AppColors.softGreen,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.softGreen,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.softGreen),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: colors.outlineVariant),
      boxShadow: const [
        BoxShadow(
          color: AppColors.cardShadow,
          blurRadius: 20,
          offset: Offset(0, 6),
        ),
      ],
    );
  }
}

String _rating(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _number(int value) => NumberFormat.decimalPattern('fr_FR').format(value);

class _CalorieRing extends StatelessWidget {
  const _CalorieRing({required this.current, required this.target});

  final int current;
  final int target;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 10,
              color: colors.outlineVariant,
            ),
          ),
          SizedBox(
            width: 104,
            height: 104,
            child: CircularProgressIndicator(
              value: fraction,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              color: AppColors.macroCalories,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _number(current),
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              Text(
                '/ ${_number(target)} kcal',
                style: AppTextStyles.caption.copyWith(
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

    return SizedBox(
      width: 200,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 92,
                    width: double.infinity,
                    child: Image.network(
                      recipe.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const ColoredBox(color: AppColors.softGreen),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        '${match.matchPercentage}% match',
                        style: AppTextStyles.captionMedium.copyWith(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.captionMedium.copyWith(
                        fontSize: 13,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    MatchBar(
                      percentage: match.matchPercentage / 100.0,
                      height: 6,
                      showLabel: false,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      missing.isEmpty
                          ? 'Tous les ingrédients sont là'
                          : 'Manque : ${missing.take(2).join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        color: missing.isEmpty
                            ? colors.primary
                            : AppColors.orangeText,
                      ),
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
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 112,
                width: double.infinity,
                child: Image.network(
                  recipe.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: AppColors.softGreen),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (recipe.dietBadges.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.softGreen,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          recipe.dietBadges.first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.badge.copyWith(
                            fontSize: 10,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.captionMedium.copyWith(
                        fontSize: 13,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${recipe.formattedTotalTime} · ${recipe.calories} kcal',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11,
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
      ),
    );
  }
}
