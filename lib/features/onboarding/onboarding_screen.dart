import 'package:flutter/material.dart';
import 'package:recipemate/core/services/preferences_service.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/features/onboarding/widgets/onboarding_illustrations.dart';

/// 3-step welcome carousel. Owned by Farah.
///
/// [onFinished] and [onSkip] let the router (or a widget test) decide what
/// happens next, while the screen itself records that onboarding is done.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.onFinished,
    this.onSkip,
    this.persistCompletion = PreferencesService.setOnboardingCompleted,
  });

  final VoidCallback? onFinished;
  final VoidCallback? onSkip;
  final Future<void> Function() persistCompletion;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingPage {
  const _OnboardingPage({
    required this.illustration,
    required this.title,
    required this.description,
  });

  final Widget illustration;
  final String title;
  final String description;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static final List<_OnboardingPage> _pages = <_OnboardingPage>[
    _OnboardingPage(
      illustration: OnboardingIllustrations.salad(),
      title: 'Des recettes pensées pour vous.',
      description:
          'Végétarien, keto, sans gluten… RecipeMate s’adapte à vos '
          'préférences et à vos allergies.',
    ),
    _OnboardingPage(
      illustration: OnboardingIllustrations.fridge(),
      title: 'Cuisinez avec ce que vous avez déjà.',
      description:
          'Ajoutez vos ingrédients ou scannez-les : nous trouvons les '
          'recettes qui collent à votre frigo.',
    ),
    _OnboardingPage(
      illustration: OnboardingIllustrations.nutrition(),
      title: 'Atteignez vos objectifs nutrition.',
      description:
          'Suivez calories, protéines, glucides et lipides d’un coup d’œil, '
          'recette après recette.',
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _goToPage(_currentPage + 1);
    } else {
      _complete(widget.onFinished);
    }
  }

  Future<void> _complete(VoidCallback? callback) async {
    try {
      await widget.persistCompletion();
    } on Object {
      // Local storage can fail in tests or in private mode: navigation must
      // still work.
    }
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isFirstPage = _currentPage == 0;
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Stack(
        children: <Widget>[
          Column(
            children: <Widget>[
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  itemBuilder: (context, index) =>
                      _OnboardingPageView(page: _pages[index], index: index),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 40),
                child: isLastPage
                    ? _PrimaryAction(label: 'Commencer', onPressed: _next)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          TextButton(
                            onPressed: isFirstPage
                                ? () => _complete(widget.onSkip)
                                : () => _goToPage(_currentPage - 1),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              minimumSize: const Size(0, 44),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              isFirstPage ? 'Passer' : 'Retour',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 15,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          _PrimaryAction(
                            label: 'Suivant',
                            onPressed: _next,
                            showArrow: true,
                          ),
                        ],
                      ),
              ),
            ],
          ),
          if (!isLastPage)
            Positioned(
              right: 20,
              top: 56,
              child: _SkipPill(onPressed: () => _complete(widget.onSkip)),
            ),
        ],
      ),
    );
  }
}

/// Pastille « Passer » flottante dans le coin du visuel d'en-tête.
class _SkipPill extends StatelessWidget {
  const _SkipPill({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onPressed,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          child: Text(
            'Passer',
            style: AppTextStyles.buttonSmall.copyWith(
              height: 1.2,
              color: AppColors.tonalText,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton principal vert (56 px, rayon 18) ; flèche optionnelle.
class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.label,
    required this.onPressed,
    this.showArrow = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: AppTextStyles.button.copyWith(fontSize: 16, color: AppColors.card),
    );
    return SizedBox(
      height: 56,
      width: showArrow ? null : double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.card,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: showArrow
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  text,
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_forward, size: 20),
                ],
              )
            : text,
      ),
    );
  }
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page, required this.index});

  final _OnboardingPage page;
  final int index;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          page.illustration,
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 36, 28, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _StepDots(current: index, total: 3),
                const SizedBox(height: 16),
                Text(
                  page.title,
                  style: AppTextStyles.titleLarge.copyWith(
                    fontSize: 30,
                    height: 1.2,
                    letterSpacing: -0.02 * 30,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  page.description,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 16,
                    height: 1.55,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Indicateur d'étape : pastille allongée (28 px) pour l'étape courante.
class _StepDots extends StatelessWidget {
  const _StepDots({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Étape ${current + 1} sur $total',
      child: Row(
        children: List<Widget>.generate(total, (index) {
          final isActive = index == current;
          return Padding(
            padding: EdgeInsets.only(right: index == total - 1 ? 0 : 6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary
                    : AppColors.onboardingDotInactive,
                borderRadius: BorderRadius.circular(4),
              ),
              child: SizedBox(width: isActive ? 28 : 8, height: 8),
            ),
          );
        }),
      ),
    );
  }
}
