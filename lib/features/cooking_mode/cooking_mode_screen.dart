import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:recipemate/core/data/recipe_database.dart';
import 'package:recipemate/core/models/recipe.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/features/cooking_mode/controllers/cooking_controller.dart';
import 'package:recipemate/features/cooking_mode/step_durations.dart';
import 'package:recipemate/shared/widgets/app_buttons.dart';
import 'package:recipemate/shared/widgets/secondary_app_bar.dart';

/// Immersive step-by-step cooking screen with a per-step timer.
/// Owned by Molka.
class CookingModeScreen extends ConsumerWidget {
  const CookingModeScreen({this.recipeId, super.key});

  final String? recipeId;

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final resolvedId = recipeId ?? 'rec_1';
    final recipe = ref.watch(recipeByIdProvider(resolvedId));

    if (recipe == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: const SecondaryAppBar(title: 'Mode cuisine'),
        body: _EmptyCookingState(
          title: 'Recette introuvable',
          message: 'Cette recette n’est plus disponible.',
          onBack: () => _goBack(context),
        ),
      );
    }

    final state = ref.watch(cookingControllerProvider(recipe.id));
    final controller = ref.read(cookingControllerProvider(recipe.id).notifier);

    ref.listen(cookingControllerProvider(recipe.id), (previous, next) {
      if (!(previous?.isCompleted ?? false) && next.isCompleted) {
        _completeRecipe(context, ref, recipe);
      }
    });

    if (recipe.instructions.isEmpty || state.totalSteps == 0) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          leading: IconButton(
            icon: Icon(Icons.close_rounded, color: colors.onSurface),
            onPressed: () => _goBack(context),
          ),
          title: Text(
            recipe.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.captionMedium.copyWith(
              color: colors.onSurface,
            ),
          ),
        ),
        body: _EmptyCookingState(
          title: 'Aucune étape disponible',
          message:
              'Cette recette ne contient pas encore d’étapes de préparation.',
          onBack: () => _goBack(context),
        ),
      );
    }

    final safeStep = state.currentStep.clamp(0, recipe.instructions.length - 1);
    final instruction = recipe.instructions[safeStep];
    final isLastStep = safeStep == state.totalSteps - 1;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: state.isCompleted
          ? SafeArea(child: _completionView(context, recipe, controller))
          : _stepView(
              context,
              recipe,
              instruction,
              safeStep,
              state,
              controller,
              isLastStep,
            ),
    );
  }

  Widget _stepView(
    BuildContext context,
    Recipe recipe,
    String instruction,
    int step,
    CookingState state,
    CookingController controller,
    bool isLastStep,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 52, 20, 30),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 82),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(context, recipe, step, state.totalSteps),
                  const SizedBox(height: 16),
                  _progressBar(state, step),
                  const SizedBox(height: 16),
                  _stepImage(recipe, step),
                  const SizedBox(height: 16),
                  Text(
                    stepTitle(instruction),
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    instruction,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      height: 1.55,
                      color: AppColors.cookingInstructionText,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 16),
                  if (state.hasTimer)
                    _timerCard(state, controller)
                  else
                    _noTimerCard(),
                  const SizedBox(height: 16),
                  _navButtons(state, controller, isLastStep),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, Recipe recipe, int step, int total) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Quitter le mode cuisine',
          child: Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _goBack(context),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                recipe.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Étape ${step + 1} sur $total',
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.softGreen,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wb_sunny_outlined,
                size: 14,
                color: AppColors.tonalText,
              ),
              const SizedBox(width: 5),
              Text(
                'Écran actif',
                style: AppTextStyles.badge.copyWith(color: AppColors.tonalText),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _progressBar(CookingState state, int step) {
    return Row(
      children: [
        for (var i = 0; i < state.totalSteps; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: i <= step ? AppColors.primary : AppColors.scannerMockBar,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _stepImage(Recipe recipe, int stepIndex) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 200,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              recipe.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(
                color: AppColors.softGreen,
                child: Center(
                  child: Icon(
                    Icons.restaurant_rounded,
                    size: 48,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: -6,
              child: Text(
                (stepIndex + 1).toString().padLeft(2, '0'),
                style: GoogleFonts.poppins(
                  fontSize: 96,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: AppColors.darkBg.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timerCard(CookingState state, CookingController controller) {
    final status = state.isRunning
        ? 'En cours'
        : (state.remainingSeconds == 0 ? 'Terminé' : 'Prêt à démarrer');
    final total = state.stepDurations[state.currentStep];
    final elapsed = total <= 0 ? 0.0 : 1 - state.remainingSeconds / total;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            height: 76,
            child: CustomPaint(
              painter: _TimerRingPainter(fraction: elapsed.clamp(0.0, 1.0)),
              child: Center(
                child: Text(
                  formatTimer(state.remainingSeconds),
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Minuteur',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Réinitialiser',
            child: Material(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: controller.resetTimer,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.restart_alt_rounded,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: state.isRunning ? 'Pause' : 'Démarrer',
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: controller.toggleTimer,
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Icon(
                    state.isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 24,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noTimerCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Cette étape ne nécessite pas de minuteur.',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navButtons(
    CookingState state,
    CookingController controller,
    bool isLastStep,
  ) {
    final canGoBack = state.currentStep > 0;
    return Row(
      children: [
        SizedBox(
          width: 120,
          height: 58,
          child: Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: canGoBack ? controller.previousStep : null,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.chipBorder, width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.chevron_left_rounded,
                      size: 20,
                      color: canGoBack
                          ? AppColors.textPrimary
                          : AppColors.disabledText,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Précédent',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: canGoBack
                                ? AppColors.textPrimary
                                : AppColors.disabledText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 58,
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: controller.nextStep,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isLastStep ? 'Terminer la recette' : 'Suivant',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      isLastStep
                          ? Icons.check_rounded
                          : Icons.chevron_right_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Marks the recipe as finished: deducts used ingredients via
  /// [pantryControllerProvider] (Firestore when signed in, local fallback
  /// otherwise) and mirrors to [recipeDatabaseProvider] for popularity/stats.
  void _completeRecipe(BuildContext context, WidgetRef ref, Recipe recipe) {
    unawaited(
      ref.read(pantryControllerProvider.notifier).consumeForRecipe(recipe),
    );
    ref.read(recipeDatabaseProvider.notifier).recordRecipeCompletion(recipe);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Recette terminée — ingrédients retirés du frigo et nutrition '
            'ajoutée à vos repas du jour.',
          ),
        ),
      );
  }

  Widget _completionView(
    BuildContext context,
    Recipe recipe,
    CookingController controller,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.softGreen,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.celebration_outlined,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Bravo, c’est prêt !',
              style: AppTextStyles.titleLarge.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Vous avez terminé « ${recipe.title} ».\nBon appétit !',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 26),
            PrimaryButton(
              label: 'Retour à la recette',
              icon: Icons.arrow_back_rounded,
              onPressed: () => _goBack(context),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: controller.restart,
              child: const Text('Recommencer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({required this.fraction});

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.freshBadgeBg;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    if (fraction > 0) {
      paint
        ..color = AppColors.orangeAccent
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction, false, paint);
    }
  }

  @override
  bool shouldRepaint(_TimerRingPainter old) => old.fraction != fraction;
}

class _EmptyCookingState extends StatelessWidget {
  const _EmptyCookingState({
    required this.title,
    required this.message,
    required this.onBack,
  });

  final String title;
  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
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
              title,
              style: AppTextStyles.title.copyWith(color: colors.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.bodySecondary.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Retour à la recette',
              icon: Icons.arrow_back_rounded,
              onPressed: onBack,
            ),
          ],
        ),
      ),
    );
  }
}
