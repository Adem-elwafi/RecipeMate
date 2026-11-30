import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/features/collections/add_to_collections_dialog.dart';
import 'package:recipemate/features/cooking_mode/step_durations.dart';
import 'package:recipemate/features/recipe_details/controllers/recipe_details_controller.dart';
import 'package:recipemate/features/recipe_details/recipe_lookup.dart';
import 'package:recipemate/shared/widgets/app_buttons.dart';
import 'package:recipemate/shared/widgets/app_snack_bar.dart';
import 'package:recipemate/shared/widgets/secondary_app_bar.dart';

/// Full recipe sheet with scalable ingredients, checklist and steps.
/// Owned by Molka.
class RecipeDetailsScreen extends ConsumerWidget {
  const RecipeDetailsScreen({this.recipeId, super.key});

  final String? recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final resolvedId = recipeId ?? 'rec_1';
    final recipe = ref.watch(recipeByIdProvider(resolvedId));

    if (recipe == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: const SecondaryAppBar(title: 'Recette'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.restaurant_menu_rounded,
                  size: 56,
                  color: colors.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Recette introuvable',
                  style: AppTextStyles.title.copyWith(color: colors.onSurface),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Cette recette n’est plus disponible ou son lien est invalide.',
                  style: AppTextStyles.bodySecondary.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Retour',
                  icon: Icons.arrow_back_rounded,
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final state = ref.watch(recipeDetailsControllerProvider(recipe.id));
    final controller = ref.read(
      recipeDetailsControllerProvider(recipe.id).notifier,
    );
    final isFavorite = ref.watch(favoriteIdsSetProvider).contains(recipe.id);
    final uid = ref.watch(currentUidProvider);

    final missing = recipe.ingredients
        .where(
          (item) => !state.checkedIngredientIds.contains(item.ingredient.id),
        )
        .map((item) => item.ingredient.name)
        .toList();
    final durations = buildStepDurations(recipe);

    void toggleFavorite() {
      unawaited(ref.read(favoriteActionsProvider).toggleFavorite(recipe.id));
    }

    void openCollections() {
      if (uid == null) {
        AppSnackBar.show(context, 'Connectez-vous pour gérer vos collections.');
        return;
      }
      unawaited(
        showAddToCollectionsDialog(
          context: context,
          ref: ref,
          uid: uid,
          recipeId: recipe.id,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              child: Stack(
                children: [
                  _Hero(
                    imageUrl: recipe.imageUrl,
                    isFavorite: isFavorite,
                    onBack: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/');
                      }
                    },
                    onShare: () => _share(context, recipe),
                    onCollection: openCollections,
                    onFavorite: toggleFavorite,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 346),
                    child: _body(
                      context,
                      recipe,
                      state,
                      controller,
                      missing,
                      durations,
                      isFavorite,
                      toggleFavorite,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.cream.withValues(alpha: 0),
                    AppColors.cream,
                  ],
                  stops: const [0, 0.3],
                ),
              ),
              child: _StartButton(
                onTap: () => context.push('/cooking/${recipe.id}'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    Recipe recipe,
    RecipeDetailsState state,
    RecipeDetailsController controller,
    List<String> missing,
    List<int> durations,
    bool isFavorite,
    VoidCallback toggleFavorite,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
      decoration: const BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.sheetHandle,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 22),
          _header(recipe),
          const SizedBox(height: 22),
          _infoRow(recipe, state.servings),
          const SizedBox(height: 22),
          _nutritionSection(recipe),
          const SizedBox(height: 22),
          _ingredientsSection(recipe, state, controller, missing),
          const SizedBox(height: 22),
          _stepsSection(recipe, durations),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _OutlineAction(
                  label: isFavorite
                      ? 'Dans mes favoris'
                      : 'Ajouter aux favoris',
                  icon: isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  iconColor: AppColors.favoriteOrangeDeep,
                  borderColor: AppColors.chipBorder,
                  textColor: AppColors.textPrimary,
                  onTap: toggleFavorite,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OutlineAction(
                  label: 'Liste de courses',
                  icon: Icons.shopping_cart_outlined,
                  iconColor: AppColors.tonalText,
                  borderColor: AppColors.primary,
                  textColor: AppColors.tonalText,
                  onTap: () => _shoppingList(context, missing.length),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _header(Recipe recipe) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recipe.dietBadges.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final badge in recipe.dietBadges)
                Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.softGreen,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        badge,
                        style: AppTextStyles.badge.copyWith(
                          color: AppColors.tonalText,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        const SizedBox(height: 10),
        Text(
          recipe.title,
          style: GoogleFonts.poppins(
            fontSize: 27,
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -0.27,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 5; i++)
              const Padding(
                padding: EdgeInsets.only(right: 2),
                child: Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: AppColors.orangeAccent,
                ),
              ),
            const SizedBox(width: 6),
            Text(
              _rating(recipe.rating),
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              ' (1 248 avis)',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          recipe.description,
          style: GoogleFonts.inter(
            fontSize: 15,
            height: 1.55,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _infoRow(Recipe recipe, int servings) {
    final items = <MapEntry<String, String>>[
      MapEntry('Préparation', '${recipe.prepTimeMinutes} min'),
      MapEntry('Cuisson', '${recipe.cookTimeMinutes} min'),
      MapEntry('Difficulté', recipe.difficulty),
      MapEntry('Portions', '$servings'),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      items[i].key,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      items[i].value,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _nutritionSection(Recipe recipe) {
    final tiles = <_MacroTile>[
      _MacroTile(
        recipe.calories.toString(),
        'kcal',
        recipe.calories / 2000,
        AppColors.primary,
      ),
      _MacroTile(
        '${recipe.proteinGrams.toInt()} g',
        'Protéines',
        recipe.proteinGrams / 90,
        AppColors.sage,
      ),
      _MacroTile(
        '${recipe.carbsGrams.toInt()} g',
        'Glucides',
        recipe.carbsGrams / 233,
        AppColors.orangeAccent,
      ),
      _MacroTile(
        '${recipe.fatGrams.toInt()} g',
        'Lipides',
        recipe.fatGrams / 65,
        AppColors.greyIcon,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionTitle('Nutrition'),
            Text(
              'par portion',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _NutritionTile(tile: tiles[i])),
            ],
          ],
        ),
      ],
    );
  }

  Widget _ingredientsSection(
    Recipe recipe,
    RecipeDetailsState state,
    RecipeDetailsController controller,
    List<String> missing,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _SectionTitle('Ingrédients'),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StepperButton(
                    icon: Icons.remove_rounded,
                    background: AppColors.cream,
                    foreground: AppColors.textPrimary,
                    label: 'Moins de portions',
                    onTap: () => controller.changeServings(-1),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 74,
                    child: Text(
                      '${state.servings} portions',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StepperButton(
                    icon: Icons.add_rounded,
                    background: AppColors.primary,
                    foreground: Colors.white,
                    label: 'Plus de portions',
                    onTap: () => controller.changeServings(1),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (missing.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.favoriteBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 20,
                  color: AppColors.favoriteOrangeDeep,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text:
                              '${missing.length} ingrédient'
                              '${missing.length > 1 ? 's' : ''} '
                              'manquant${missing.length > 1 ? 's' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: ' — ${missing.join(', ')}.'),
                      ],
                    ),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.allergenText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              for (var i = 0; i < recipe.ingredients.length; i++)
                _IngredientRow(
                  name: recipe.ingredients[i].ingredient.name,
                  imageUrl: recipe.ingredients[i].ingredient.imageUrl,
                  quantity: scaledQuantity(
                    recipe.ingredients[i].quantity,
                    recipe.ingredients[i].unit,
                    state.servings,
                    recipe.servings,
                  ),
                  isChecked: state.checkedIngredientIds.contains(
                    recipe.ingredients[i].ingredient.id,
                  ),
                  showDivider: i < recipe.ingredients.length - 1,
                  onChanged: () => controller.toggleIngredient(
                    recipe.ingredients[i].ingredient.id,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepsSection(Recipe recipe, List<int> durations) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Préparation'),
        const SizedBox(height: 12),
        if (recipe.instructions.isEmpty)
          Text(
            'Aucune étape renseignée pour cette recette.',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          )
        else
          for (var i = 0; i < recipe.instructions.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == recipe.instructions.length - 1 ? 0 : 12,
              ),
              child: _StepTile(
                number: i + 1,
                highlighted: i == 0,
                title: stepTitle(recipe.instructions[i]),
                description: recipe.instructions[i],
                durationSeconds: durations[i],
              ),
            ),
      ],
    );
  }

  Future<void> _share(BuildContext context, Recipe recipe) async {
    await Clipboard.setData(
      ClipboardData(text: 'recipemate://recipe/${recipe.id}'),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Lien de la recette copié')));
  }

  void _shoppingList(BuildContext context, int count) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            count == 0
                ? 'Tous les ingrédients sont déjà dans votre frigo.'
                : '$count ingrédient${count > 1 ? 's' : ''} ajouté${count > 1 ? 's' : ''} à la liste de courses.',
          ),
        ),
      );
  }
}

String _rating(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.imageUrl,
    required this.isFavorite,
    required this.onBack,
    required this.onShare,
    required this.onCollection,
    required this.onFavorite,
  });

  final String imageUrl;
  final bool isFavorite;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onCollection;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 380,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const ColoredBox(
              color: AppColors.softGreen,
              child: Icon(
                Icons.restaurant_rounded,
                size: 64,
                color: AppColors.primary,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 140,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.darkBg.withValues(alpha: 0.35),
                    AppColors.darkBg.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 52,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HeroButton(
                  icon: Icons.chevron_left_rounded,
                  label: 'Retour',
                  onTap: onBack,
                ),
                Row(
                  children: [
                    _HeroButton(
                      icon: Icons.share_outlined,
                      label: 'Partager',
                      onTap: onShare,
                    ),
                    const SizedBox(width: 10),
                    _HeroButton(
                      icon: Icons.bookmark_border_rounded,
                      label: 'Ajouter à une collection',
                      onTap: onCollection,
                    ),
                    const SizedBox(width: 10),
                    _HeroButton(
                      icon: isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      label: 'Favori',
                      color: AppColors.favoriteOrangeDeep,
                      onTap: onFavorite,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.textPrimary,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.card.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.play_arrow_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Commencer à cuisiner',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.borderColor,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color borderColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 20, color: foreground),
          ),
        ),
      ),
    );
  }
}

class _MacroTile {
  const _MacroTile(this.value, this.label, this.fraction, this.color);

  final String value;
  final String label;
  final double fraction;
  final Color color;
}

class _NutritionTile extends StatelessWidget {
  const _NutritionTile({required this.tile});

  final _MacroTile tile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: CustomPaint(
              painter: _RingPainter(
                fraction: tile.fraction.clamp(0.0, 1.0),
                color: tile.color,
              ),
              child: Center(
                child: Text(
                  tile.value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tile.label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.trackMuted;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, paint);
    paint.color = color;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * fraction, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color;
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    required this.name,
    required this.imageUrl,
    required this.quantity,
    required this.isChecked,
    required this.showDivider,
    required this.onChanged,
  });

  final String name;
  final String? imageUrl;
  final String quantity;
  final bool isChecked;
  final bool showDivider;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: isChecked ? AppColors.freshBadgeBg : AppColors.favoriteBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        isChecked
            ? Icons.check_circle_outline_rounded
            : Icons.shopping_basket_outlined,
        size: 20,
        color: isChecked ? AppColors.primary : AppColors.favoriteOrangeDeep,
      ),
    );
    return InkWell(
      onTap: onChanged,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(bottom: BorderSide(color: AppColors.dividerLight))
              : null,
        ),
        child: Row(
          children: [
            if (imageUrl == null || imageUrl!.isEmpty)
              fallback
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl!,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isChecked ? 'Dans votre frigo' : 'Manquant',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: isChecked
                          ? AppColors.tonalText
                          : AppColors.orangeText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              quantity,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: isChecked,
                onChanged: (_) => onChanged(),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                activeColor: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.highlighted,
    required this.title,
    required this.description,
    required this.durationSeconds,
  });

  final int number;
  final bool highlighted;
  final String title;
  final String description;
  final int durationSeconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: highlighted ? AppColors.primary : AppColors.freshBadgeBg,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: highlighted ? Colors.white : AppColors.tonalText,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (durationSeconds > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.freshBadgeBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 13,
                          color: AppColors.tonalText,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${durationSeconds ~/ 60} min',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.tonalText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
