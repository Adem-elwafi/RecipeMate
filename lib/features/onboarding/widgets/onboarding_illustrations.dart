import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:recipemate/core/config/app_assets.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';

/// Hauteur du visuel d'en-tête des trois pages (maquette : 470 px).
const double onboardingHeroHeight = 470;

/// Rayon des coins inférieurs du visuel d'en-tête.
const double _heroRadius = 48;

/// Visuels d'en-tête de l'onboarding, fidèles à `RecipeMate.html`.
abstract final class OnboardingIllustrations {
  /// Page 1 : assiettes sur fond vert doux + pastille « Végétarien ».
  static Widget salad() => const _HeroFrame(
    color: AppColors.softGreen,
    child: Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned(
          left: 70,
          top: 120,
          child: _RoundPhoto(
            asset: onboardingSaladAsset,
            size: 250,
            shadow: true,
          ),
        ),
        Positioned(
          left: -30,
          top: 310,
          child: _RoundPhoto(
            asset: onboardingBuddhaAsset,
            size: 140,
            ringed: true,
          ),
        ),
        Positioned(
          right: -24,
          top: 96,
          child: _RoundPhoto(
            asset: onboardingPorridgeAsset,
            size: 130,
            ringed: true,
          ),
        ),
        Positioned(left: 206, top: 340, child: _DietChip()),
      ],
    ),
  );

  /// Page 2 : photo du réfrigérateur + pastilles flottantes.
  static Widget fridge() => const _HeroFrame(
    color: AppColors.onboardingFridgeBg,
    child: Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned(
          left: -60,
          top: 70,
          width: 510,
          height: 400,
          child: Image(
            image: AssetImage(onboardingFridgeAsset),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
        Positioned(left: 20, top: 150, child: _IngredientChip()),
        Positioned(right: 18, top: 330, child: _RecipesCountCard()),
      ],
    ),
  );

  /// Page 3 : carte de suivi nutritionnel sur fond vert primaire.
  static Widget nutrition() => const _HeroFrame(
    color: AppColors.primary,
    child: Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Positioned(top: 40, left: -15, child: _OutlineRing(diameter: 420)),
        Padding(padding: EdgeInsets.only(top: 40), child: _NutritionCard()),
      ],
    ),
  );
}

class _HeroFrame extends StatelessWidget {
  const _HeroFrame({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: onboardingHeroHeight,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(_heroRadius),
        ),
      ),
      child: child,
    );
  }
}

class _RoundPhoto extends StatelessWidget {
  const _RoundPhoto({
    required this.asset,
    required this.size,
    this.shadow = false,
    this.ringed = false,
  });

  final String asset;
  final double size;
  final bool shadow;
  final bool ringed;

  @override
  Widget build(BuildContext context) {
    final photo = ClipOval(
      child: Image(
        image: AssetImage(asset),
        width: size,
        height: size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Anneau de 6 px de la couleur du fond, comme la bordure de la maquette.
        border: ringed
            ? Border.all(color: AppColors.softGreen, width: 6)
            : null,
        boxShadow: shadow
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.25),
                  blurRadius: 44,
                  offset: const Offset(0, 22),
                ),
              ]
            : null,
      ),
      child: photo,
    );
  }
}

/// Carte blanche flottante (ombre douce, rayon 16).
class _FloatingCard extends StatelessWidget {
  const _FloatingCard({required this.padding, required this.child});

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TwoLineLabel extends StatelessWidget {
  const _TwoLineLabel({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: AppTextStyles.buttonSmall.copyWith(
            fontSize: 13,
            height: 1.2,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          subtitle,
          style: AppTextStyles.body.copyWith(
            fontSize: 11,
            height: 1.2,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _DietChip extends StatelessWidget {
  const _DietChip();

  @override
  Widget build(BuildContext context) {
    return _FloatingCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.check, size: 18, color: AppColors.card),
          ),
          const SizedBox(width: 10),
          const _TwoLineLabel(title: 'Végétarien', subtitle: 'Sans gluten'),
        ],
      ),
    );
  }
}

class _IngredientChip extends StatelessWidget {
  const _IngredientChip();

  @override
  Widget build(BuildContext context) {
    return _FloatingCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: const Image(
              image: AssetImage(onboardingTomatoAsset),
              width: 36,
              height: 36,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 10),
          const _TwoLineLabel(title: 'Tomates', subtitle: '4 pièces'),
        ],
      ),
    );
  }
}

class _RecipesCountCard extends StatelessWidget {
  const _RecipesCountCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '12 recettes',
            style: AppTextStyles.display.copyWith(
              fontSize: 20,
              height: 1.3,
              letterSpacing: 0,
              color: AppColors.card,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'possibles ce soir',
            style: AppTextStyles.body.copyWith(
              fontSize: 12,
              height: 1.2,
              color: AppColors.softGreen,
            ),
          ),
        ],
      ),
    );
  }
}

class _OutlineRing extends StatelessWidget {
  const _OutlineRing({required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.softGreen.withValues(alpha: 0.2)),
      ),
    );
  }
}

class _NutritionCard extends StatelessWidget {
  const _NutritionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(28),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.forestGreen.withValues(alpha: 0.3),
            blurRadius: 48,
            offset: const Offset(0, 24),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Semantics(
                label: '1 420 kcal sur 2 000',
                child: const _CalorieRing(progress: 0.71),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Aujourd’hui',
                      style: AppTextStyles.body.copyWith(
                        fontSize: 12,
                        height: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Encore 580 kcal',
                      style: AppTextStyles.subtitle.copyWith(
                        height: 1.25,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _MacroBar(
            label: 'Protéines',
            value: '68 / 90 g',
            fraction: 0.76,
            color: AppColors.primary,
          ),
          const SizedBox(height: 18),
          const _MacroBar(
            label: 'Glucides',
            value: '140 / 250 g',
            fraction: 0.56,
            color: AppColors.orangeAccent,
          ),
          const SizedBox(height: 18),
          const _MacroBar(
            label: 'Lipides',
            value: '38 / 65 g',
            fraction: 0.58,
            color: AppColors.sage,
          ),
        ],
      ),
    );
  }
}

class _CalorieRing extends StatelessWidget {
  const _CalorieRing({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: CustomPaint(
        painter: _RingPainter(progress: progress),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '1 420',
                style: AppTextStyles.display.copyWith(
                  fontSize: 20,
                  height: 1.3,
                  letterSpacing: 0,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '/ 2 000 kcal',
                style: AppTextStyles.body.copyWith(
                  fontSize: 11,
                  height: 1.2,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Anneau de 12 px (disque 104 px, trou central 80 px).
    const thickness = 12.0;
    final rect = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..color = AppColors.trackMuted;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    paint.color = AppColors.primary;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String value;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.body.copyWith(fontSize: 13, height: 1.2);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.buttonSmall.copyWith(
                  fontSize: 13,
                  height: 1.2,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(value, style: style.copyWith(color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 8,
            child: ColoredBox(
              color: AppColors.dividerLight,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fraction,
                  heightFactor: 1,
                  child: ColoredBox(color: color),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
