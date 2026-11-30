import 'dart:async';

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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: colors.onSurface),
          onPressed: () => _goBack(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              recipe.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.captionMedium.copyWith(
                color: colors.onSurface,
              ),
            ),
            Text(
              'Étape ${safeStep + 1} sur ${state.totalSteps}',
              style: AppTextStyles.caption.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.softGreen,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 14,
                  color: AppColors.tonalGreenText,
                ),
                const SizedBox(width: 4),
                Text(
                  'Écran actif',
                  style: AppTextStyles.badge.copyWith(
                    fontSize: 11,
                    color: AppColors.tonalGreenText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: state.isCompleted
          ? _completionView(context, recipe, controller)
          : _stepView(
              context,
              recipe,
              instruction,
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
    CookingState state,
    CookingController controller,
    bool isLastStep,
  ) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        children: [
          _progressBar(state),
          const SizedBox(height: 20),
          _stepImage(recipe, state.currentStep),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              stepTitle(instruction),
              style: AppTextStyles.title.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              instruction,
              style: AppTextStyles.bodySecondary.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (state.hasTimer)
            _timerCard(context, state, controller)
          else
            _noTimerCard(context),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlineButtonWidget(
                  label: 'Précédent',
                  icon: Icons.arrow_back_rounded,
                  isFullWidth: true,
                  onPressed: state.currentStep == 0
                      ? null
                      : controller.previousStep,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: isLastStep ? 'Terminer' : 'Suivant',
                  icon: isLastStep
                      ? Icons.check_rounded
                      : Icons.arrow_forward_rounded,
                  isFullWidth: true,
                  onPressed: controller.nextStep,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _progressBar(CookingState state) {
    return Row(
      children: [
        for (var i = 0; i < state.totalSteps; i++)
          Expanded(
            child: Container(
              height: 6,
              margin: EdgeInsets.only(right: i == state.totalSteps - 1 ? 0 : 6),
              decoration: BoxDecoration(
                color: i <= state.currentStep
                    ? AppColors.primary
                    : AppColors.softGreen,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
      ],
    );
  }

  Widget _stepImage(Recipe recipe, int stepIndex) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 190,
            width: double.infinity,
            child: Image.network(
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
          ),
        ),
        Positioned(
          left: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              (stepIndex + 1).toString().padLeft(2, '0'),
              style: AppTextStyles.button.copyWith(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _timerCard(
    BuildContext context,
    CookingState state,
    CookingController controller,
  ) {
    final colors = Theme.of(context).colorScheme;
    final status = state.isRunning
        ? 'En cours'
        : (state.remainingSeconds == 0 ? 'Terminé' : 'Prêt à démarrer');
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            formatTimer(state.remainingSeconds),
            style: GoogleFonts.poppins(
              fontSize: 44,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.02 * 44,
              color: state.isRunning ? colors.primary : colors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Minuteur',
                style: AppTextStyles.captionMedium.copyWith(
                  color: colors.onSurface,
                ),
              ),
              Text(
                ' · ',
                style: AppTextStyles.caption.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              Text(
                status,
                style: AppTextStyles.caption.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: controller.resetTimer,
                icon: const Icon(Icons.restart_alt_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.softGreenLight,
                  foregroundColor: AppColors.primary,
                ),
              ),
              const SizedBox(width: 20),
              Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: controller.toggleTimer,
                  child: SizedBox(
                    width: 58,
                    height: 58,
                    child: Icon(
                      state.isRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _noTimerCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.softGreenLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Cette étape ne nécessite pas de minuteur.',
              style: AppTextStyles.bodySecondary.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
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
    final colors = Theme.of(context).colorScheme;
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
              style: AppTextStyles.titleLarge.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: 10),
            Text(
              'Vous avez terminé « ${recipe.title} ».\nBon appétit !',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySecondary.copyWith(
                color: colors.onSurfaceVariant,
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
