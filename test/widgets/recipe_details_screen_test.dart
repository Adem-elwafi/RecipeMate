import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/features/recipe_details/recipe_details_screen.dart';

void main() {
  testWidgets('the missing-ingredients banner follows the checkboxes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(780, 3000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: RecipeDetailsScreen(recipeId: 'rec_1')),
      ),
    );
    await tester.pumpAndSettle();

    // Recette du jour: 5 ingrédients, 4 dans le frigo (sans l'huile d'olive).
    expect(find.textContaining('1 ingrédient manquant'), findsOneWidget);

    // Cocher l'ingrédient restant (5e case) retire la bannière.
    await tester.ensureVisible(find.byType(Checkbox).at(4));
    await tester.tap(find.byType(Checkbox).at(4));
    await tester.pumpAndSettle();
    expect(find.textContaining('manquant'), findsNothing);

    // Décocher le poulet fait réapparaître la bannière.
    await tester.ensureVisible(find.byType(Checkbox).at(0));
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 ingrédient manquant'), findsOneWidget);
  });
}
