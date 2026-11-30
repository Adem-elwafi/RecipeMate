import 'package:flutter/material.dart';

/// Design tokens for RecipeMate colors.
///
/// Les couleurs ci-dessous sont celles de la palette de référence : aucun
/// code HEX approximatif ni couleur Material par défaut n'est utilisé pour les
/// écrans clairs. Les seules valeurs dérivées sont des transparences de ces
/// mêmes couleurs (ombres, bordures) ou les fonds du thème sombre, conservé
/// pour les écrans autres que l'authentification.
abstract final class AppColors {
  // Palette de référence (codes HEX imposés)
  static const Color primary = Color(0xFF527C43);
  static const Color sage = Color(0xFFA8C982);
  static const Color softGreen = Color(0xFFDDEBCB);
  static const Color cream = Color(0xFFF5F2E9);
  static const Color card = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF292D27);
  static const Color greyIcon = Color(0xFF858B7D);
  static const Color textSecondary = Color(0xFF5E6457);
  static const Color orangeAccent = Color(0xFFE9A65A);
  static const Color orangeText = Color(0xFF9A5A12);
  static const Color error = Color(0xFFB3261E);

  // Alias sémantiques : ils pointent tous vers la palette exacte.
  static const Color tonalGreenText = textPrimary;
  static const Color primaryDark = primary;
  static const Color primaryLight = primary;
  static const Color softGreenLight = softGreen;
  static const Color background = cream;
  static const Color scaffoldBackground = cream;
  static const Color surface = card;
  static const Color textMuted = greyIcon;
  static const Color iconGrey = greyIcon;
  static const Color success = primary;
  static const Color successContainer = softGreen;
  static const Color orangeContainer = cream;
  static const Color favoriteIcon = orangeAccent;
  static const Color errorContainer = card;
  static const Color info = textSecondary;
  static const Color infoContainer = cream;

  // Bordures : gris de la palette ou variante très claire autorisée.
  static const Color border = Color(0x1F292D27); // rgba(41, 45, 39, 0.12)
  static const Color borderSubtle = Color(0x1F858B7D); // gris #858B7D à 12 %

  // Ombres douces des cartes (transparences des couleurs de la palette).
  static const Color cardShadow = Color(0x14292D27); // rgba(41, 45, 39, 0.08)
  static const Color primaryShadow = Color(
    0x28527C43,
  ); // rgba(82, 124, 67, 0.16)

  // Nutri-Score : nuances de la palette de référence, sans couleur approximative.
  static const Color nutriScoreA = primary;
  static const Color nutriScoreB = sage;
  static const Color nutriScoreC = orangeAccent;
  static const Color nutriScoreD = orangeText;
  static const Color nutriScoreE = error;

  // Nutrition & Macros
  static const Color macroCalories = orangeAccent;
  static const Color macroProtein = sage;
  static const Color macroCarbs = orangeAccent;
  static const Color macroFat = greyIcon;

  // Jetons issus de `00 · Design system` (boutons, champs, navigation, anneaux).
  static const Color trackMuted = Color(
    0xFFEEE9DD,
  ); // piste anneau / bord carte
  static const Color disabledBg = Color(0xFFE7E3D8);
  static const Color disabledText = Color(0xFF8E9386);
  static const Color favoriteBg = Color(0xFFFCEFDF);
  static const Color favoriteOrangeDeep = Color(0xFFC97A22);
  static const Color tonalText = Color(0xFF3F6233);
  static const Color errorSoftBg = Color(0xFFFBEDEB);
  static const Color cardShadowSoft = Color(0x0D292D27); // rgba(41,45,39,.05)
  static const Color navBorder = Color(0xFFECE7DA);
  static const Color darkBadgeBg = Color(0xFF2F4227);
  static const Color darkBadgeText = Color(0xFFC4DDA3);

  // Jetons des écrans Splash / Onboarding / Auth (`RecipeMate.html`).
  static const Color splashTagline = Color(0xFFC9DDB2);
  static const Color onboardingFridgeBg = Color(0xFFE9EEDF);
  static const Color onboardingDotInactive = Color(0xFFC9D9B5);

  // Thème sombre : conservé pour les écrans autres que l'authentification.
  static const Color darkBackground = Color(0xFF1C1F1A);
  static const Color darkBg = Color(0xFF1C1F1A);
  static const Color darkCard = Color(0xFF262A23);

  // Additional nutrition & UI tokens used by Fridge/Scanner/Product/AI features
  static const Color macroSugars = Color(0xFFF3D3A8);
  static const Color macroSalt = Color(0xFFC9C3B4);
  static const Color orangeSoft = Color(0xFFF7D3A6);
  static const Color chipBorder = Color(0xFFE4DFD2);
  static const Color freshBadgeBg = Color(0xFFEEF3E6);
  static const Color neutralBadgeBg = Color(0xFFF2EFE7);
  static const Color forestGreen = Color(0xFF2F4A27);
  static const Color scannerHint = Color(0xFFD6D9CF);
  static const Color sheetHandle = Color(0xFFD9D4C6);
  static const Color outlineMuted = Color(0xFFDCD7CA);
  static const Color productHeroBg = Color(0xFFE8F0F7);
  static const Color dividerLight = Color(0xFFF0ECE2);
  static const Color allergenText = Color(0xFF7A4A10);
  static const Color scannerMockBgMid = Color(0xFF4A4D45);
  static const Color scannerMockBgDark = Color(0xFF2A2C27);
  static const Color scannerMockCard = Color(0xFFF4F1E8);
  static const Color scannerMockBar = Color(0xFFDDD8CB);
  static const Color cookingInstructionText = Color(0xFF3C4137);
}
