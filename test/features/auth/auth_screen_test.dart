import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:recipemate/core/config/app_assets.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_theme.dart';
import 'package:recipemate/features/auth/auth_screen.dart';

import '../../helpers/svg_asset_finder.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDownAll(() => GoogleFonts.config.allowRuntimeFetching = true);

  Future<void> pumpAuthScreen(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AuthScreen())),
    );
  }

  Finder field(int index) => find.byType(TextField).at(index);

  Future<void> tapText(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('AuthScreen', () {
    testWidgets('affiche le formulaire de connexion', (tester) async {
      await pumpAuthScreen(tester);

      expect(find.text('Bon retour !'), findsOneWidget);
      expect(
        find.text('Connectez-vous pour retrouver vos recettes.'),
        findsOneWidget,
      );
      expect(findSvgAsset(appLeafAssetPath), findsOneWidget);
      expect(find.text('E-mail'), findsOneWidget);
      expect(find.text('Mot de passe'), findsOneWidget);
      expect(find.text('Continuer avec Google'), findsOneWidget);
      expect(find.text('Nom complet'), findsNothing);
    });

    testWidgets('valide les champs obligatoires avant toute connexion', (
      tester,
    ) async {
      await pumpAuthScreen(tester);

      await tapText(tester, 'Se connecter');

      expect(find.text('L’e-mail est obligatoire.'), findsOneWidget);
      expect(find.text('Le mot de passe est obligatoire.'), findsOneWidget);
    });

    testWidgets('refuse une adresse e-mail invalide', (tester) async {
      await pumpAuthScreen(tester);

      await tester.enterText(field(0), 'pas-un-email');
      await tester.enterText(field(1), 'secret1');
      await tapText(tester, 'Se connecter');

      expect(find.text('Entrez une adresse e-mail valide.'), findsOneWidget);
    });

    testWidgets('bascule vers l’inscription et valide la confirmation', (
      tester,
    ) async {
      await pumpAuthScreen(tester);

      await tapText(tester, 'Créer un compte');

      expect(find.text('Créer un compte'), findsOneWidget);
      expect(find.text('Nom complet'), findsOneWidget);
      expect(find.text('Confirmer le mot de passe'), findsOneWidget);
      expect(find.text('S’inscrire avec Google'), findsOneWidget);

      await tester.enterText(field(2), 'secret1');
      await tester.enterText(field(3), 'autre1');
      await tapText(tester, 'Créer mon compte');

      expect(
        find.text('Les mots de passe ne correspondent pas.'),
        findsOneWidget,
      );
      expect(
        find.text('Vous devez accepter les conditions pour continuer.'),
        findsOneWidget,
      );
    });

    testWidgets('reste clair même quand le thème sombre est actif', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const AuthScreen(),
          ),
        ),
      );

      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        AppColors.cream,
      );
      final fieldTheme = Theme.of(tester.element(field(0)));
      expect(fieldTheme.colorScheme.surface, AppColors.card);
      expect(fieldTheme.colorScheme.primary, AppColors.primary);
      expect(fieldTheme.colorScheme.onSurface, AppColors.textPrimary);

      final googleButton = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      expect(
        googleButton.style!.foregroundColor!.resolve(<WidgetState>{}),
        AppColors.textPrimary,
      );
      expect(
        googleButton.style!.side!.resolve(<WidgetState>{})!.color,
        AppColors.outlineMuted,
      );
    });

    testWidgets('affiche le formulaire de mot de passe oublié', (tester) async {
      await pumpAuthScreen(tester);

      await tapText(tester, 'Mot de passe oublié ?');

      expect(find.text('Réinitialiser le mot de passe'), findsOneWidget);
      expect(find.text('Envoyer le lien'), findsOneWidget);
      expect(find.text('Mot de passe'), findsNothing);
      expect(find.text('Continuer avec Google'), findsNothing);
    });
  });
}
