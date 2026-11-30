import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:recipemate/features/add_recipe/add_recipe_screen.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDownAll(() => GoogleFonts.config.allowRuntimeFetching = true);

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AddRecipeScreen())),
    );
  }

  testWidgets('affiche les sections du formulaire', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Nouvelle recette'), findsOneWidget);
    expect(find.text('Titre de la recette'), findsOneWidget);
    expect(find.text('Ingrédients'), findsOneWidget);
    expect(find.text('Étapes'), findsOneWidget);
    expect(find.text('Valeurs nutritionnelles'), findsOneWidget);
    expect(find.text('Publier la recette'), findsOneWidget);
  });

  testWidgets('valide les champs avant toute sauvegarde Firebase', (
    tester,
  ) async {
    await pumpScreen(tester);

    final saveButton = find.text('Publier la recette');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Le nom de la recette est obligatoire.'), findsOneWidget);
    expect(find.text('La description est obligatoire.'), findsOneWidget);
    expect(find.text('L’ingrédient est obligatoire.'), findsOneWidget);
    expect(find.text('L’étape est obligatoire.'), findsOneWidget);
  });

  testWidgets('ajoute et supprime dynamiquement un ingrédient', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Ingrédient 1'), findsOneWidget);
    final addButton = find.text('+ Ajouter un ingrédient');
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(find.text('Ingrédient 2'), findsOneWidget);

    final removeButtons = find.byTooltip('Supprimer l’ingrédient');
    expect(removeButtons, findsNWidgets(2));
    await tester.ensureVisible(removeButtons.first);
    await tester.pumpAndSettle();
    await tester.tap(removeButtons.first);
    await tester.pumpAndSettle();
    expect(removeButtons, findsNothing);
  });

  testWidgets('affiche les champs E11 (photo, difficulté, fibres)', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Changer la photo'), findsOneWidget);
    expect(find.text('Difficulté'), findsOneWidget);
    expect(find.text('Fibres (facultatif)'), findsOneWidget);
    expect(find.text('Régimes'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add_recipe_photo_button')));
    await tester.pumpAndSettle();
    expect(find.text('Galerie'), findsOneWidget);
    expect(find.text('Appareil photo'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    final category = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(category);
    await tester.pumpAndSettle();
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(find.text('Entrées'), findsWidgets);
    expect(find.text('Snacks'), findsOneWidget);
  });

  testWidgets('supprime une étape et conserve la suivante', (tester) async {
    await pumpScreen(tester);

    final addStep = find.text('+ Ajouter une étape');
    await tester.ensureVisible(addStep);
    await tester.pumpAndSettle();
    await tester.tap(addStep);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byWidgetPredicate(_hintIs('Étape 1')),
      'Première',
    );
    await tester.enterText(
      find.byWidgetPredicate(_hintIs('Étape 2')),
      'Deuxième',
    );
    await tester.pumpAndSettle();

    final remove = find.byTooltip('Supprimer l’étape').first;
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();

    expect(find.text('Deuxième'), findsOneWidget);
    expect(find.text('Première'), findsNothing);
  });
}

bool Function(Widget) _hintIs(String hint) =>
    (widget) => widget is TextField && widget.decoration?.hintText == hint;
