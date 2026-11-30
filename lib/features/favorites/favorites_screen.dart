import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/core/utils/recipe_lookup.dart';
import 'package:recipemate/features/collections/add_to_collections_dialog.dart';
import 'package:recipemate/features/favorites/library_widgets.dart';
import 'package:recipemate/shared/widgets/app_snack_bar.dart';
import 'package:recipemate/shared/widgets/secondary_app_bar.dart';

/// Point B1 : liste des favoris de l'utilisateur (onglet « Favoris » de
/// « Ma bibliothèque »).
///
/// Les identifiants viennent de Firestore ; les recettes elles-mêmes sont
/// résolues depuis le catalogue, les recettes de l'utilisateur et les documents
/// partagés `recipes/{id}`. La bascule passe par le service partagé
/// `favoritesServiceProvider`.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  String _query = '';

  Future<void> _toggleFavorite(String recipeId) async {
    try {
      await ref.read(favoritesServiceProvider).toggleFavorite(recipeId);
    } on Object catch (error, stackTrace) {
      debugPrint('[Favoris] bascule impossible : $error\n$stackTrace');
      if (mounted) {
        AppSnackBar.show(context, 'Impossible de modifier le favori.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(currentUidProvider);
    if (uid == null) {
      return const Scaffold(
        // Point B : même la version « déconnecté » doit rester quitteable.
        appBar: SecondaryAppBar(title: 'Mes favoris'),
        body: _FavoritesMessage(
          icon: Icons.lock_outline,
          message: 'Connectez-vous pour voir vos favoris.',
        ),
      );
    }

    final favoriteIdsAsync = ref.watch(favoriteIdsProvider(uid));
    final userRecipesAsync = ref.watch(userRecipesProvider(uid));
    final sharedRecipesAsync = ref.watch(sharedRecipesProvider);
    final collectionsCount =
        ref.watch(collectionsProvider(uid)).valueOrNull?.length ?? 0;
    final ids = favoriteIdsAsync.valueOrNull ?? const <String>[];

    final allRecipes = RecipeLookup.all(
      userRecipesAsync.value ?? const <Recipe>[],
      sharedRecipesAsync.value ?? const <Recipe>[],
    );
    final recipes = <Recipe>[];
    for (final id in ids) {
      final selected = allRecipes
          .where((Recipe item) => item.id == id)
          .firstOrNull;
      if (selected != null) {
        // Le flag local de l'asset ne fait pas foi : le stream Firestore
        // des favoris est la source de vérité sur cet écran.
        recipes.add(selected.copyWith(isFavorite: true));
      }
    }
    final needle = _query.trim().toLowerCase();
    final visible = needle.isEmpty
        ? recipes
        : recipes
              .where((r) => r.title.toLowerCase().contains(needle))
              .toList(growable: false);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 56),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Ma bibliothèque',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: AppColors.textPrimary,
                        letterSpacing: 0,
                        height: 1.2,
                      ),
                    ),
                  ),
                  _AddRecipeButton(
                    onTap: () => GoRouter.maybeOf(context)?.push('/add-recipe'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              LibraryTabs(
                favoritesCount: ids.length,
                collectionsCount: collectionsCount,
                collectionsSelected: false,
              ),
              const SizedBox(height: 18),
              _SearchField(
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: favoriteIdsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _FavoritesMessage(
                    icon: Icons.error_outline,
                    message: 'Impossible de charger les favoris : $error',
                  ),
                  data: (_) {
                    if (ids.isEmpty) {
                      return const _FavoritesMessage(
                        icon: Icons.favorite_border,
                        message: "Aucune recette en favori pour l'instant",
                      );
                    }
                    if (recipes.isEmpty) {
                      return const _FavoritesMessage(
                        icon: Icons.favorite_border,
                        message: 'Ces recettes ne sont plus disponibles.',
                      );
                    }
                    if (visible.isEmpty) {
                      return const _FavoritesMessage(
                        icon: Icons.search_off,
                        message:
                            'Aucun favori ne correspond à votre recherche.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: visible.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 18),
                      itemBuilder: (context, index) {
                        final recipe = visible[index];
                        return _FavoriteTile(
                          key: ValueKey<String>('favorite_${recipe.id}'),
                          recipe: recipe,
                          onOpen: () =>
                              GoRouter.maybeOf(context)
                                  ?.push('/recipe/${recipe.id}'),
                          onToggle: () => _toggleFavorite(recipe.id),
                          onAddToCollection: () => showAddToCollectionsDialog(
                            context: context,
                            ref: ref,
                            uid: uid,
                            recipeId: recipe.id,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddRecipeButton extends StatelessWidget {
  const _AddRecipeButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.textPrimary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.add, size: 16, color: AppColors.card),
                const SizedBox(width: 6),
                Text(
                  'Ma recette',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.card,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.chipBorder),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.search, size: 18, color: AppColors.greyIcon),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText: 'Rechercher dans mes favoris',
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.greyIcon,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    required this.recipe,
    required this.onOpen,
    required this.onToggle,
    required this.onAddToCollection,
    super.key,
  });

  final Recipe recipe;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  final VoidCallback onAddToCollection;

  @override
  Widget build(BuildContext context) {
    final meta = AppTextStyles.caption.copyWith(
      fontSize: 12,
      height: 1.2,
      color: AppColors.textSecondary,
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.cardShadowSoft,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 88,
              height: 88,
              child: LibraryImage(imageUrl: recipe.imageUrl),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: InkWell(
              onTap: onOpen,
              // Accès à « Ajouter à une collection » sans surcharger la carte.
              onLongPress: onAddToCollection,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    (recipe.category.trim().isEmpty
                            ? (recipe.dietBadges
                                      .where(
                                        (b) => b.toLowerCase() != 'healthy',
                                      )
                                      .firstOrNull ??
                                  recipe.dietBadges.firstOrNull ??
                                  'Recette')
                            : recipe.category)
                        .toUpperCase(),
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.6,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    recipe.title,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 15,
                      height: 1.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Text('${recipe.calories} kcal', style: meta),
                      const SizedBox(width: 12),
                      Text('${recipe.totalTimeMinutes} min', style: meta),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Material(
            color: AppColors.favoriteBg,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onToggle,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Tooltip(
                  message: 'Retirer des favoris',
                  child: Icon(
                    Icons.favorite,
                    size: 20,
                    color: AppColors.favoriteOrangeDeep,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoritesMessage extends StatelessWidget {
  const _FavoritesMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 64, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
