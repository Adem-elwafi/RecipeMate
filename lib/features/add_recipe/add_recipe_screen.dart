import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:recipemate/core/models/ingredient.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/services/auth_error_mapper.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/core/utils/recipe_keywords.dart';
import 'package:recipemate/features/add_recipe/utils/recipe_validators.dart';
import 'package:recipemate/shared/widgets/app_snack_bar.dart';
import 'package:recipemate/shared/widgets/dashed_border.dart';

/// Ligne d'ingrédient : « quantité + unité » dans un seul champ (« 400 g »)
/// et le nom de l'ingrédient. Chaque ligne possède ses contrôleurs, libérés
/// dans `dispose()`.
class _IngredientInput {
  _IngredientInput({String name = '', String quantity = ''})
    : nameController = TextEditingController(text: name),
      quantityController = TextEditingController(text: quantity),
      key = UniqueKey();

  final Key key;
  final TextEditingController nameController;
  final TextEditingController quantityController;

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
  }
}

/// Ligne d'étape de préparation.
class _StepInput {
  _StepInput({String text = ''})
    : controller = TextEditingController(text: text),
      key = UniqueKey();

  final Key key;
  final TextEditingController controller;

  void dispose() => controller.dispose();
}

final RegExp _quantityPattern = RegExp(r'^\s*(\d+(?:[.,]\d+)?)\s*(.*)$');

/// Formulaire d'ajout de recette (Farah), aligné sur `12 · Ajouter une recette`
/// de RecipeMate.html. Utilise le modèle partagé [Recipe] et enregistre via
/// FirestoreService.
class AddRecipeScreen extends ConsumerStatefulWidget {
  const AddRecipeScreen({super.key});

  @override
  ConsumerState<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends ConsumerState<AddRecipeScreen> {
  // Catégories imposées par le cahier des charges (E11).
  static const List<String> _categories = <String>[
    'Entrées',
    'Plats',
    'Desserts',
    'Petit-déjeuner',
    'Snacks',
  ];

  static const List<String> _difficulties = <String>[
    'Facile',
    'Moyen',
    'Difficile',
  ];

  static const List<String> _dietOptions = <String>[
    'Végétarien',
    'Vegan',
    'Sans gluten',
    'Keto',
    'Pescétarien',
  ];

  static const List<String> _allergenOptions = <String>[
    'Gluten',
    'Lait',
    'Œufs',
    'Arachides',
    'Poisson',
    'Soja',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _prepTimeController = TextEditingController(text: '15');
  final _cookTimeController = TextEditingController(text: '20');
  final _caloriesController = TextEditingController(text: '350');
  final _proteinController = TextEditingController(text: '15');
  final _carbsController = TextEditingController(text: '40');
  final _fatController = TextEditingController(text: '12');
  // Fibres par portion (facultatif mais validé si saisi).
  final _fiberController = TextEditingController();

  final List<_IngredientInput> _ingredients = <_IngredientInput>[
    _IngredientInput(),
  ];
  final List<_StepInput> _steps = <_StepInput>[_StepInput()];

  final Set<String> _selectedDiets = <String>{};
  final Set<String> _selectedAllergens = <String>{};
  String _category = 'Plats';
  String _difficulty = 'Facile';
  int _servings = 2;

  XFile? _pickedImage;
  Uint8List? _pickedBytes;
  bool _isSaving = false;
  // Visibilité par défaut, modifiable depuis le formulaire.
  bool _isPublic = true;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _prepTimeController.dispose();
    _cookTimeController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _fiberController.dispose();
    for (final ingredient in _ingredients) {
      ingredient.dispose();
    }
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    AppSnackBar.show(context, message);
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  /// La photo peut venir de la galerie ou de l'appareil photo.
  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await ref
          .read(storageServiceProvider)
          .pickRecipeImage(source);
      if (file != null) {
        final bytes = await file.readAsBytes();
        if (!mounted) {
          return;
        }
        setState(() {
          _pickedImage = file;
          _pickedBytes = bytes;
        });
      }
    } on Object catch (error) {
      _showMessage('Sélection de l’image impossible : $error');
    }
  }

  Future<void> _choosePhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galerie'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Appareil photo'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source != null) {
      await _pickImage(source);
    }
  }

  void _reorderSteps(int oldIndex, int newIndex) {
    setState(() {
      final target = newIndex;
      final moved = _steps.removeAt(oldIndex);
      _steps.insert(target, moved);
    });
  }

  /// Sépare « 400 g » en quantité (400) et unité (« g »).
  ({double quantity, String unit}) _parseQuantity(String text) {
    final match = _quantityPattern.firstMatch(text);
    if (match == null) {
      return (quantity: 0, unit: 'pièce');
    }
    final unit = match.group(2)!.trim();
    return (
      quantity: double.parse(match.group(1)!.replaceAll(',', '.')),
      unit: unit.isEmpty ? 'pièce' : unit,
    );
  }

  /// Validation, upload, sauvegarde complète et redirection.
  ///
  /// En cas d'erreur réseau, aucun contrôleur n'est vidé : la saisie reste
  /// disponible et l'utilisateur peut réessayer immédiatement.
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showMessage('Connectez-vous pour ajouter une recette.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      var imageUrl = '';
      if (_pickedImage != null) {
        imageUrl = await ref
            .read(storageServiceProvider)
            .uploadRecipeImage(
              file: _pickedImage!,
              uid: user.uid,
              fileName: '${DateTime.now().microsecondsSinceEpoch}.jpg',
            );
      }

      final ingredients = _ingredients
          .map((input) {
            final parsed = _parseQuantity(input.quantityController.text);
            return RecipeIngredient(
              ingredient: Ingredient(
                id: input.nameController.text.trim().toLowerCase().replaceAll(
                  RegExp(r'\s+'),
                  '_',
                ),
                name: input.nameController.text.trim(),
                category: IngredientCategory.other,
                defaultUnit: parsed.unit,
              ),
              quantity: parsed.quantity,
              unit: parsed.unit,
            );
          })
          .toList(growable: false);

      final fiberText = _fiberController.text.trim();
      final fiberGrams = fiberText.isEmpty
          ? 0.0
          : double.parse(fiberText.replaceAll(',', '.'));

      final recipe = Recipe(
        id: 'recipe_${DateTime.now().microsecondsSinceEpoch}',
        // Métadonnées demandées pour `recipes/{recipeId}`.
        authorId: user.uid,
        isPublic: _isPublic,
        ingredientKeywords: RecipeKeywords.fromIngredients(ingredients),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        imageUrl: imageUrl,
        prepTimeMinutes: int.parse(_prepTimeController.text.trim()),
        cookTimeMinutes: int.parse(_cookTimeController.text.trim()),
        calories: int.parse(_caloriesController.text.trim()),
        proteinGrams: double.parse(
          _proteinController.text.trim().replaceAll(',', '.'),
        ),
        carbsGrams: double.parse(
          _carbsController.text.trim().replaceAll(',', '.'),
        ),
        fatGrams: double.parse(_fatController.text.trim().replaceAll(',', '.')),
        fiberGrams: fiberGrams,
        ingredients: ingredients,
        instructions: _steps
            .map((step) => step.controller.text.trim())
            .where((text) => text.isNotEmpty)
            .toList(growable: false),
        // `dietBadges` est conservé pour les anciens écrans qui affichent la
        // catégorie comme premier badge.
        category: _category,
        difficulty: _difficulty,
        dietTags: _selectedDiets.toList(growable: false),
        dietBadges: <String>[_category, ..._selectedDiets],
        allergens: _selectedAllergens.toList(growable: false),
        servings: _servings,
      );

      await ref
          .read(firestoreServiceProvider)
          .saveRecipe(uid: user.uid, recipe: recipe);

      if (!mounted) {
        return;
      }
      final choice = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Recette ajoutée !'),
          content: Text(
            '« ${recipe.title} » est maintenant dans vos recettes.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('done'),
              child: const Text('Terminer'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('details'),
              child: const Text('Voir la recette'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop('again'),
              child: const Text('Ajouter une autre'),
            ),
          ],
        ),
      );
      if (!mounted) {
        return;
      }
      switch (choice) {
        case 'again':
          _resetForm();
        case 'details':
          // On empile le détail pour garder un retour fonctionnel.
          await context.push('/recipe/${recipe.id}');
        default:
          context.pop();
      }
    } on Object catch (error, stackTrace) {
      debugPrint('[Ajout recette] $error\n$stackTrace');
      _showMessage(
        '${AuthErrorMapper.message(error)} Vos données ont été conservées.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _titleController.clear();
    _descriptionController.clear();
    _fiberController.clear();
    setState(() {
      for (final ingredient in _ingredients) {
        ingredient.nameController.clear();
        ingredient.quantityController.clear();
      }
      for (final step in _steps) {
        step.controller.clear();
      }
      _selectedDiets.clear();
      _selectedAllergens.clear();
      _pickedImage = null;
      _pickedBytes = null;
      _category = 'Plats';
      _difficulty = 'Facile';
      _servings = 2;
      _isPublic = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: colors.surfaceContainerHighest,
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            topPadding > 52 ? topPadding : 52,
            20,
            36,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeader(colors),
              const SizedBox(height: 18),
              _buildPhoto(colors),
              const SizedBox(height: 18),
              _buildGeneralCard(colors),
              const SizedBox(height: 18),
              _buildIngredientsCard(colors),
              const SizedBox(height: 18),
              _buildStepsCard(colors),
              const SizedBox(height: 18),
              _buildNutritionCard(colors),
              const SizedBox(height: 18),
              _buildTagsCard(colors),
              const SizedBox(height: 18),
              // Indicateur visible pendant l'upload ImgBB/Storage puis
              // l'enregistrement Firestore.
              if (_isSaving)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(minHeight: 3),
                ),
              _buildPublishButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme colors) {
    return Row(
      children: <Widget>[
        Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const Key('add_recipe_close_button'),
            borderRadius: BorderRadius.circular(14),
            onTap: _close,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.close_rounded,
                size: 20,
                color: colors.onSurface,
                semanticLabel: 'Fermer',
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Nouvelle recette',
            style: AppTextStyles.title.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
        ),
        TextButton(
          onPressed: () =>
              _showMessage('Les brouillons ne sont pas encore disponibles.'),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.tonalText,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Text(
            'Brouillon',
            style: AppTextStyles.buttonSmall.copyWith(
              color: AppColors.tonalText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhoto(ColorScheme colors) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (_pickedBytes != null)
              Image.memory(_pickedBytes!, fit: BoxFit.cover)
            else
              DecoratedBox(
                decoration: const BoxDecoration(color: AppColors.softGreen),
                child: Icon(
                  Icons.restaurant_menu_rounded,
                  size: 56,
                  color: AppColors.primary.withValues(alpha: 0.5),
                ),
              ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Material(
                color: AppColors.card.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: const Key('add_recipe_photo_button'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: _choosePhotoSource,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: SizedBox(
                      height: 40,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.photo_camera_outlined,
                            size: 16,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Changer la photo',
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneralCard(ColorScheme colors) {
    return _Card(
      gap: 14,
      children: <Widget>[
        _Labeled(
          label: 'Titre de la recette',
          child: TextFormField(
            controller: _titleController,
            style: _inputText(colors),
            decoration: _decoration(colors, hint: 'Ex. Salade de quinoa'),
            validator: (value) =>
                RecipeValidators.minLength(value, 'Le nom de la recette', 3),
          ),
        ),
        _Labeled(
          label: 'Description',
          child: TextFormField(
            controller: _descriptionController,
            minLines: 3,
            maxLines: 3,
            style: _inputText(colors).copyWith(height: 1.5),
            decoration: _decoration(
              colors,
              hint: 'Présentez votre recette en quelques mots',
              vertical: 12,
              horizontal: 14,
            ),
            validator: (value) =>
                RecipeValidators.minLength(value, 'La description', 10),
          ),
        ),
        _Labeled(
          label: 'Catégorie',
          child: DropdownButtonFormField<String>(
            initialValue: _category,
            style: _inputText(colors),
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            decoration: _decoration(colors, horizontal: 12),
            items: _categories
                .map(
                  (value) => DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _category = value ?? _categories.first),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _Labeled(
                label: 'Préparation',
                child: TextFormField(
                  controller: _prepTimeController,
                  keyboardType: TextInputType.number,
                  style: _inputText(colors),
                  decoration: _decoration(colors, suffix: 'min'),
                  validator: (value) =>
                      RecipeValidators.positiveInteger(value, 'La préparation'),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Labeled(
                label: 'Cuisson',
                child: TextFormField(
                  controller: _cookTimeController,
                  keyboardType: TextInputType.number,
                  style: _inputText(colors),
                  decoration: _decoration(colors, suffix: 'min'),
                  validator: (value) =>
                      RecipeValidators.positiveInteger(value, 'La cuisson'),
                ),
              ),
            ),
          ],
        ),
        _Labeled(
          label: 'Difficulté',
          child: _Segmented(
            options: _difficulties,
            selected: _difficulty,
            onSelected: (value) => setState(() => _difficulty = value),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Portions',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  _StepperButton(
                    tooltip: 'Moins',
                    label: '−',
                    background: colors.surface,
                    foreground: colors.onSurface,
                    onTap: _servings > 1
                        ? () => setState(() => _servings -= 1)
                        : null,
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '$_servings',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StepperButton(
                    tooltip: 'Plus',
                    label: '+',
                    background: AppColors.primary,
                    foreground: AppColors.card,
                    onTap: () => setState(() => _servings += 1),
                  ),
                ],
              ),
            ),
          ],
        ),
        // `isPublic` est enregistré dans `recipes/{id}` et pilote la
        // visibilité de la recette pour les autres membres.
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Recette publique',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                  Text(
                    _isPublic
                        ? 'Les autres membres pourront la consulter.'
                        : 'La recette restera privée.',
                    style: AppTextStyles.badge.copyWith(
                      fontWeight: FontWeight.w400,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _isPublic,
              onChanged: (value) => setState(() => _isPublic = value),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIngredientsCard(ColorScheme colors) {
    return _Card(
      gap: 12,
      children: <Widget>[
        const _CardTitle('Ingrédients'),
        for (var index = 0; index < _ingredients.length; index++)
          _buildIngredientRow(colors, index),
        _AddButton(
          label: '+ Ajouter un ingrédient',
          onTap: () => setState(() => _ingredients.add(_IngredientInput())),
        ),
      ],
    );
  }

  Widget _buildIngredientRow(ColorScheme colors, int index) {
    final input = _ingredients[index];
    return Row(
      key: input.key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 84,
          child: TextFormField(
            controller: input.quantityController,
            style: _inputText(colors).copyWith(fontSize: 14),
            decoration: _decoration(
              colors,
              hint: '200 g',
              height: 46,
              radius: 12,
              horizontal: 10,
            ),
            validator: (value) {
              final required = RecipeValidators.required(value, 'La quantité');
              if (required != null) {
                return required;
              }
              return _quantityPattern.hasMatch(value!) ? null : 'Ex. 200 g';
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextFormField(
            controller: input.nameController,
            style: _inputText(colors).copyWith(fontSize: 14),
            decoration: _decoration(
              colors,
              hint: 'Ingrédient ${index + 1}',
              height: 46,
              radius: 12,
              horizontal: 12,
            ),
            validator: (value) =>
                RecipeValidators.required(value, 'L’ingrédient'),
          ),
        ),
        if (_ingredients.length > 1) ...<Widget>[
          const SizedBox(width: 8),
          _RemoveButton(
            tooltip: 'Supprimer l’ingrédient',
            top: 3,
            onTap: () => setState(() {
              _ingredients.removeAt(index).dispose();
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildStepsCard(ColorScheme colors) {
    return _Card(
      gap: 12,
      children: <Widget>[
        const _CardTitle('Étapes'),
        // Appui long sur une étape pour la déplacer.
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: _reorderSteps,
          children: <Widget>[
            for (var index = 0; index < _steps.length; index++)
              ReorderableDelayedDragStartListener(
                key: _steps[index].key,
                index: index,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: index == _steps.length - 1 ? 0 : 12,
                  ),
                  child: _buildStepRow(colors, index),
                ),
              ),
          ],
        ),
        _AddButton(
          label: '+ Ajouter une étape',
          onTap: () => setState(() => _steps.add(_StepInput())),
        ),
      ],
    );
  }

  Widget _buildStepRow(ColorScheme colors, int index) {
    final input = _steps[index];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          margin: const EdgeInsets.only(top: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${index + 1}',
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.card,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            controller: input.controller,
            minLines: 2,
            maxLines: 4,
            style: _inputText(colors).copyWith(fontSize: 14, height: 1.45),
            decoration: _decoration(
              colors,
              hint: 'Étape ${index + 1}',
              radius: 12,
              horizontal: 12,
              vertical: 10,
            ),
            validator: (value) => RecipeValidators.required(value, 'L’étape'),
          ),
        ),
        if (_steps.length > 1) ...<Widget>[
          const SizedBox(width: 10),
          _RemoveButton(
            tooltip: 'Supprimer l’étape',
            top: 2,
            onTap: () => setState(() {
              _steps.removeAt(index).dispose();
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildNutritionCard(ColorScheme colors) {
    Widget field(
      String label,
      TextEditingController controller,
      String unit,
      FormFieldValidator<String> validator,
    ) {
      return _Labeled(
        label: label,
        small: true,
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: _inputText(colors),
          decoration: _decoration(
            colors,
            suffix: unit,
            height: 46,
            radius: 12,
            horizontal: 12,
          ),
          validator: validator,
        ),
      );
    }

    return _Card(
      gap: 12,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            const Flexible(child: _CardTitle('Valeurs nutritionnelles')),
            Text(
              'par portion',
              style: AppTextStyles.badge.copyWith(
                fontWeight: FontWeight.w400,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: field(
                'Calories',
                _caloriesController,
                'kcal',
                (value) =>
                    RecipeValidators.positiveInteger(value, 'Les calories'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: field(
                'Protéines',
                _proteinController,
                'g',
                (value) =>
                    RecipeValidators.positiveNumber(value, 'Les protéines'),
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: field(
                'Glucides',
                _carbsController,
                'g',
                (value) =>
                    RecipeValidators.positiveNumber(value, 'Les glucides'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: field(
                'Lipides',
                _fatController,
                'g',
                (value) =>
                    RecipeValidators.positiveNumber(value, 'Les lipides'),
              ),
            ),
          ],
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: field(
                'Fibres (facultatif)',
                _fiberController,
                'g',
                (value) => RecipeValidators.optionalPositiveNumber(
                  value,
                  'Les fibres',
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Spacer(),
          ],
        ),
      ],
    );
  }

  Widget _buildTagsCard(ColorScheme colors) {
    Widget chips(List<String> options, Set<String> selected) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final option in options)
            _TagChip(
              label: option,
              selected: selected.contains(option),
              onTap: () => setState(
                () => selected.contains(option)
                    ? selected.remove(option)
                    : selected.add(option),
              ),
            ),
        ],
      );
    }

    return _Card(
      gap: 12,
      children: <Widget>[
        const _CardTitle('Régimes'),
        chips(_dietOptions, _selectedDiets),
        const SizedBox(height: 4),
        const _CardTitle('Allergènes'),
        chips(_allergenOptions, _selectedAllergens),
      ],
    );
  }

  Widget _buildPublishButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryShadow,
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        key: const Key('add_recipe_submit_button'),
        onPressed: _isSaving ? null : _save,
        icon: const Icon(Icons.send_outlined, size: 20),
        label: Text(
          _isSaving ? 'Enregistrement...' : 'Publier la recette',
          style: AppTextStyles.button.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.card,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.card,
          elevation: 0,
          minimumSize: const Size(double.infinity, 60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }

  TextStyle _inputText(ColorScheme colors) =>
      AppTextStyles.body.copyWith(color: colors.onSurface);

  InputDecoration _decoration(
    ColorScheme colors, {
    String? hint,
    String? suffix,
    double height = 50,
    double radius = 14,
    double horizontal = 14,
    double? vertical,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.body.copyWith(
        fontSize: 14,
        color: colors.onSurfaceVariant.withValues(alpha: 0.7),
      ),
      suffixText: suffix,
      suffixStyle: AppTextStyles.caption.copyWith(
        fontWeight: FontWeight.w500,
        color: colors.onSurfaceVariant,
      ),
      filled: false,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(
        horizontal: horizontal,
        vertical: vertical ?? (height - 20) / 2,
      ),
      enabledBorder: border(AppColors.outlineMuted),
      focusedBorder: border(AppColors.primary),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error),
      border: border(AppColors.outlineMuted),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children, required this.gap});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.subtitle.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({
    required this.label,
    required this.child,
    this.small = false,
  });

  final String label;
  final Widget child;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          style: (small ? AppTextStyles.badge : AppTextStyles.caption).copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < options.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(options[i]),
                child: Container(
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: options[i] == selected
                        ? colors.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: options[i] == selected
                        ? const <BoxShadow>[
                            BoxShadow(
                              color: AppColors.border,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    options[i],
                    style: AppTextStyles.buttonSmall.copyWith(
                      fontSize: 13,
                      color: options[i] == selected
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
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.tooltip,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String tooltip;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Text(
                label,
                style: AppTextStyles.button.copyWith(
                  fontSize: 18,
                  color: onTap == null
                      ? foreground.withValues(alpha: 0.4)
                      : foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({
    required this.tooltip,
    required this.onTap,
    required this.top,
  });

  final String tooltip;
  final VoidCallback onTap;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.errorSoftBg,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.remove_rounded,
                size: 16,
                color: AppColors.error,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: DashedBorder(
        color: AppColors.sage,
        fill: AppColors.freshBadgeBg,
        child: SizedBox(
          height: 46,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.buttonSmall.copyWith(
                color: AppColors.tonalText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : colors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.chipBorder,
          ),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: AppTextStyles.buttonSmall.copyWith(
              fontSize: 13,
              color: selected ? AppColors.card : colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
