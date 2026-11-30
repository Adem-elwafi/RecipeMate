import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';

/// Clean, elegant placeholder widget for screens awaiting feature implementation.
/// Adheres strictly to RecipeMate Design System tokens:
/// - Cream background `#F5F2E9`
/// - Rounded card (24px radius, white `#FFFFFF`, subtle border `#EEE9DD`)
/// - Feature icon badge in primary `#527C43`
/// - Owner badge in softGreen `#DDEBCB`
/// - Typography: Poppins headings, Inter body & captions
class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder({
    required this.title,
    required this.owner,
    required this.icon,
    required this.description,
    super.key,
    this.extraDetail,
    this.showBackButton = false,
    this.appBar,
  });

  final String title;
  final String owner;
  final IconData icon;
  final String description;
  final String? extraDetail;
  final bool showBackButton;

  /// Point B/C : en-tête injecté par l'écran qui utilise ce placeholder.
  /// Les onglets racines passent l'en-tête RecipeMate, les pages secondaires
  /// passent l'en-tête de retour. S'il est absent, on garde l'ancien bouton
  /// retour pour ne pas casser les écrans existants.
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surfaceContainerHighest,
      appBar:
          appBar ??
          (showBackButton
              ? AppBar(
                  backgroundColor: colors.surfaceContainerHighest,
                  elevation: 0,
                  leading: IconButton(
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: colors.onSurface,
                    ),
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                )
              : null),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: colors.outlineVariant),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: colors.onSurface.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon badge
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.16),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(icon, size: 32, color: colors.onPrimary),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.title.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Owner Badge
                  Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Responsable : $owner',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Description
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySecondary.copyWith(
                      height: 1.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  // Extra Detail (e.g. recipe ID, barcode)
                  if (extraDetail != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Text(
                        extraDetail!,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Status indicator pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.tertiaryContainer,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.construction_rounded,
                          size: 14,
                          color: colors.onTertiaryContainer,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            "En attente d'implémentation",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  Divider(height: 1, color: colors.outlineVariant),
                  const SizedBox(height: 12),

                  // Button to view Design System Playground
                  TextButton.icon(
                    onPressed: () => context.push('/playground'),
                    icon: Icon(
                      Icons.palette_outlined,
                      size: 18,
                      color: colors.primary,
                    ),
                    label: Text(
                      'Voir le catalogue des composants (Playground)',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
