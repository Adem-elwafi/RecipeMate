import 'package:flutter/material.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/models/recipe_collection.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/core/utils/recipe_lookup.dart';
import 'package:recipemate/features/favorites/library_widgets.dart';

/// Grille 2 colonnes : tuile « Nouvelle collection » puis une carte par
/// collection (mosaïque de miniatures, nom, compteur, renommer / supprimer).
class CollectionsGrid extends StatelessWidget {
  const CollectionsGrid({
    required this.collections,
    required this.recipes,
    required this.onCreate,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    super.key,
  });

  final List<RecipeCollection> collections;
  final List<Recipe> recipes;
  final VoidCallback onCreate;
  final ValueChanged<RecipeCollection> onOpen;
  final ValueChanged<RecipeCollection> onRename;
  final ValueChanged<RecipeCollection> onDelete;

  @override
  Widget build(BuildContext context) {
    final cells = <Widget>[
      _NewCollectionTile(onTap: onCreate),
      for (final collection in collections)
        _CollectionCard(
          key: ValueKey<String>('collection_${collection.id}'),
          collection: collection,
          thumbnails: collection.recipeIds
              .map((id) => RecipeLookup.find(id, recipes))
              .whereType<Recipe>()
              .map((r) => r.imageUrl)
              .take(3)
              .toList(growable: false),
          onOpen: () => onOpen(collection),
          onRename: () => onRename(collection),
          onDelete: () => onDelete(collection),
        ),
    ];
    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 2) {
      if (i > 0) {
        rows.add(const SizedBox(height: 14));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: cells[i]),
              const SizedBox(width: 14),
              Expanded(
                child: i + 1 < cells.length ? cells[i + 1] : const SizedBox(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _NewCollectionTile extends StatelessWidget {
  const _NewCollectionTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: const _DashedBorderPainter(
        color: AppColors.sage,
        radius: 22,
      ),
      child: Material(
        color: AppColors.freshBadgeBg,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 226),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.add, size: 22, color: AppColors.card),
                ),
                const SizedBox(height: 10),
                Text(
                  'Nouvelle collection',
                  style: AppTextStyles.buttonSmall.copyWith(
                    color: AppColors.tonalText,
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

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 2.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          rect.deflate(strokeWidth / 2),
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.collection,
    required this.thumbnails,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    super.key,
  });

  final RecipeCollection collection;
  final List<String> thumbnails;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  Widget _thumb(int index) => LibraryImage(
    imageUrl: index < thumbnails.length ? thumbnails[index] : '',
  );

  @override
  Widget build(BuildContext context) {
    final count = collection.recipeIds.length;
    return Container(
      padding: const EdgeInsets.all(8),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onOpen,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 148,
                child: Row(
                  children: <Widget>[
                    Expanded(child: _thumb(0)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Expanded(child: _thumb(1)),
                          const SizedBox(height: 4),
                          Expanded(child: _thumb(2)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 2),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    onTap: onOpen,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          collection.name,
                          style: AppTextStyles.title.copyWith(
                            fontSize: 14,
                            height: 1.3,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          count > 1 ? '$count recettes' : '$count recette',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12,
                            height: 1.2,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                _SmallAction(
                  tooltip: 'Renommer',
                  icon: Icons.edit_outlined,
                  background: AppColors.cream,
                  foreground: AppColors.textSecondary,
                  onTap: onRename,
                ),
                const SizedBox(width: 4),
                _SmallAction(
                  tooltip: 'Supprimer',
                  icon: Icons.delete_outline,
                  background: AppColors.errorSoftBg,
                  foreground: AppColors.error,
                  onTap: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.tooltip,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, size: 15, color: foreground),
          ),
        ),
      ),
    );
  }
}

/// Confirmation de suppression (maquette `10 · Collections (suppression)`).
class DeleteCollectionDialog extends StatelessWidget {
  const DeleteCollectionDialog({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.errorSoftBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.delete_outline,
                size: 24,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Supprimer « $name » ?',
              style: AppTextStyles.title.copyWith(
                fontSize: 20,
                height: 1.3,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'La collection sera supprimée. '
              'Les recettes restent dans vos favoris.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        backgroundColor: AppColors.card,
                        side: const BorderSide(
                          color: AppColors.chipBorder,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: AppTextStyles.button,
                      ),
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Annuler'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: AppColors.card,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: AppTextStyles.button,
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Supprimer'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
