import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:recipemate/core/config/app_assets.dart';
import 'package:recipemate/core/config/app_config.dart';
import 'package:recipemate/core/services/startup_resolver.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';

/// Écran de lancement affiché pendant que l'application décide où aller.
/// Propriété de Farah. La décision est déléguée à [StartupResolver].
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    // Point 1 : durée configurable, 6 secondes par défaut.
    this.duration = AppConfig.splashDurationSeconds,
    this.resolveDestination = StartupResolver.resolve,
    this.onDestination,
  });

  final Duration duration;
  final Future<SplashDestination> Function() resolveDestination;
  final void Function(SplashDestination)? onDestination;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  late final Animation<double> _scale = Tween<double>(
    begin: 0.86,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

  Timer? _timer;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _navigate);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _navigate() async {
    if (_isNavigating) {
      return;
    }
    _isNavigating = true;

    SplashDestination destination;
    try {
      destination = await widget.resolveDestination();
    } on Object {
      // Si les préférences sont indisponibles, l'onboarding reste la valeur
      // la plus sûre (aucune session Firebase n'est supposée).
      destination = SplashDestination.onboarding;
    }
    if (!mounted) {
      return;
    }

    final callback = widget.onDestination;
    if (callback != null) {
      callback(destination);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Anneaux décoratifs concentriques (520 px et 380 px).
            const _SplashRing(diameter: 520, alpha: 0.18),
            const _SplashRing(diameter: 380, alpha: 0.22),
            FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 112,
                      height: 112,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(34),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: AppColors.forestGreen.withValues(
                              alpha: 0.28,
                            ),
                            blurRadius: 40,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      child: SvgPicture.asset(
                        appLogoAssetPath,
                        width: 70,
                        height: 70,
                        // Point 9 : texte alternatif en français.
                        semanticsLabel: 'Logo RecipeMate',
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'RecipeMate',
                      style: AppTextStyles.display.copyWith(
                        fontSize: 38,
                        height: 1.2,
                        letterSpacing: -0.02 * 38,
                        color: AppColors.card,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Eat healthy. Cook smarter.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 16,
                        height: 1.2,
                        color: AppColors.softGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Mangez sainement. Cuisinez malin.',
                      style: AppTextStyles.body.copyWith(
                        fontSize: 14,
                        height: 1.2,
                        color: AppColors.splashTagline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 96,
              child: Semantics(
                label: 'Chargement',
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _SplashDot(color: AppColors.cream),
                    SizedBox(width: 10),
                    _SplashDot(color: AppColors.sage),
                    SizedBox(width: 10),
                    _SplashDot(color: AppColors.orangeAccent),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashRing extends StatelessWidget {
  const _SplashRing({required this.diameter, required this.alpha});

  final double diameter;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return OverflowBox(
      maxWidth: diameter,
      maxHeight: diameter,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.softGreen.withValues(alpha: alpha),
          ),
        ),
      ),
    );
  }
}

class _SplashDot extends StatelessWidget {
  const _SplashDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const SizedBox(width: 10, height: 10),
    );
  }
}
