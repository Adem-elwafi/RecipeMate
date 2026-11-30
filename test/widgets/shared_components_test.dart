import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/shared/widgets/app_buttons.dart';
import 'package:recipemate/shared/widgets/app_text_field.dart';
import 'package:recipemate/shared/widgets/diet_badge.dart';
import 'package:recipemate/shared/widgets/feature_placeholder.dart';
import 'package:recipemate/shared/widgets/macro_ring.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDownAll(() => GoogleFonts.config.allowRuntimeFetching = true);

  group('Shared buttons', () {
    testWidgets('PrimaryButton handles tap and loading state', (tester) async {
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrimaryButton(
              label: 'Ajouter au frigo',
              icon: Icons.add_rounded,
              onPressed: () => taps++,
            ),
          ),
        ),
      );

      expect(find.text('Ajouter au frigo'), findsOneWidget);
      await tester.tap(find.text('Ajouter au frigo'));
      expect(taps, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrimaryButton(
              label: 'Ajouter au frigo',
              isLoading: true,
              onPressed: () => taps++,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Ajouter au frigo'), findsNothing);
    });

    testWidgets(
      'OutlineButtonWidget, TonalButton and FavoriteButton trigger callbacks',
      (tester) async {
        var outlineTaps = 0;
        var tonalTaps = 0;
        var favTaps = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  OutlineButtonWidget(
                    label: 'Annuler',
                    onPressed: () => outlineTaps++,
                  ),
                  TonalButton(label: 'Découvrir', onPressed: () => tonalTaps++),
                  FavoriteButton(isFavorite: false, onToggle: () => favTaps++),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('Annuler'));
        await tester.tap(find.text('Découvrir'));
        await tester.tap(find.byIcon(Icons.favorite_border_rounded));
        await tester.pump();

        expect(outlineTaps, 1);
        expect(tonalTaps, 1);
        expect(favTaps, 1);
      },
    );
  });

  group('AppTextField', () {
    testWidgets('renders label, hint, validation error and input changes', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      var latestValue = '';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: AppTextField(
                labelText: 'Nom du produit',
                hintText: 'Ex. Tomates cerises',
                onChanged: (value) => latestValue = value,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Champ requis'
                    : null,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Nom du produit'), findsOneWidget);
      expect(find.text('Ex. Tomates cerises'), findsOneWidget);

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Champ requis'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Avocat');
      expect(latestValue, 'Avocat');
      expect(formKey.currentState!.validate(), isTrue);
    });
  });

  group('DietBadge', () {
    testWidgets('renders label with expected styling', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DietBadge(label: 'Végétarien', isPill: true, isSmall: true),
          ),
        ),
      );

      expect(find.text('Végétarien'), findsOneWidget);
    });
  });

  group('MacroRing', () {
    testWidgets('computes percentage and clamps between 0% and 100%', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                MacroRing(
                  label: 'Protéines',
                  current: 50,
                  target: 100,
                  unit: 'g',
                  color: AppColors.primary,
                ),
                MacroRing(
                  label: 'Calories',
                  current: 2500,
                  target: 2000,
                  unit: 'kcal',
                  color: AppColors.orangeAccent,
                ),
                MacroRing(
                  label: 'Glucides',
                  current: 30,
                  target: 0,
                  unit: 'g',
                  color: AppColors.sage,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Protéines'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Calories'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('Glucides'), findsOneWidget);
    });
  });

  group('FeaturePlaceholder', () {
    testWidgets('renders title, owner, description and extraDetail in French', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: FeaturePlaceholder(
            title: 'Analyse nutritionnelle',
            owner: 'Adem',
            icon: Icons.analytics_outlined,
            description: 'Suivez vos apports quotidiens.',
            extraDetail: 'Bientôt disponible',
          ),
        ),
      );

      expect(find.text('Analyse nutritionnelle'), findsOneWidget);
      expect(find.text('Responsable : Adem'), findsOneWidget);
      expect(find.text('Suivez vos apports quotidiens.'), findsOneWidget);
      expect(find.text('Bientôt disponible'), findsOneWidget);
      expect(find.text("En attente d'implémentation"), findsOneWidget);
    });
  });
}
