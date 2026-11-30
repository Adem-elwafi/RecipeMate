import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:recipemate/core/config/app_assets.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/services/auth_error_mapper.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/core/theme/app_theme.dart';
import 'package:recipemate/features/auth/utils/auth_validators.dart';

enum _AuthMode { login, register, forgotPassword }

/// Authentication screen owned by Farah. Three modes share the same form
/// widget; only the visible fields and the submitted action change.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  _AuthMode _mode = _AuthMode.login;

  void _changeMode(_AuthMode mode) => setState(() => _mode = mode);

  @override
  Widget build(BuildContext context) {
    // Les écrans d'authentification (connexion, inscription, mot de passe
    // oublié/réinitialisé) restent clairs même si le thème sombre est actif :
    // la maquette impose fond crème, champs blancs, boutons verts et focus vert.
    // Seule l'apparence est forcée : aucune disposition ni interaction ne change.
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        resizeToAvoidBottomInset: true,
        body: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (_mode == _AuthMode.login) const _AuthHero(),
                    Expanded(
                      child: _AuthForm(
                        key: ValueKey<_AuthMode>(_mode),
                        mode: _mode,
                        onModeChanged: _changeMode,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bandeau photo de la connexion (250 px, coins inférieurs arrondis à 40 px).
class _AuthHero extends StatelessWidget {
  const _AuthHero();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const Image(
              image: AssetImage(authHeroAsset),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const <double>[0.4, 1],
                  colors: <Color>[
                    AppColors.textPrimary.withValues(alpha: 0),
                    AppColors.textPrimary.withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 24,
              bottom: 22,
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SvgPicture.asset(
                      appLeafAssetPath,
                      width: 26,
                      height: 26,
                      semanticsLabel: 'Logo RecipeMate',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'RecipeMate',
                    style: AppTextStyles.display.copyWith(
                      fontSize: 20,
                      letterSpacing: 0,
                      color: AppColors.card,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthForm extends ConsumerStatefulWidget {
  const _AuthForm({required this.mode, required this.onModeChanged, super.key});

  final _AuthMode mode;
  final ValueChanged<_AuthMode> onModeChanged;

  @override
  ConsumerState<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends ConsumerState<_AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _acceptedTerms = false;
  bool _termsError = false;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _setLoading(bool value) {
    if (mounted) {
      setState(() => _isLoading = value);
    }
  }

  void _showError(Object error) {
    if (mounted) {
      setState(() => _errorMessage = AuthErrorMapper.message(error));
    }
  }

  Future<void> _submit() async {
    final isFormValid = _formKey.currentState!.validate();
    final needsTerms = widget.mode == _AuthMode.register && !_acceptedTerms;
    if (needsTerms) {
      setState(() => _termsError = true);
    }
    if (!isFormValid || needsTerms) {
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      final auth = ref.read(authServiceProvider);
      final email = _emailController.text.trim();

      // Point 3 : appel réel à FirebaseAuth.sendPasswordResetEmail().
      // Firebase envoie un lien (jamais le mot de passe, qui est haché).
      if (widget.mode == _AuthMode.forgotPassword) {
        await auth.sendPasswordResetEmail(email);
        if (mounted) {
          setState(() {
            _infoMessage =
                'Un e-mail de réinitialisation a été envoyé à $email. '
                'Vérifiez votre boîte de réception et vos courriers indésirables.';
          });
        }
        return;
      }

      if (widget.mode == _AuthMode.register) {
        final credential = await auth.register(
          name: _nameController.text.trim(),
          email: email,
          password: _passwordController.text,
        );
        await _finishWithCredential(credential);
      } else {
        final credential = await auth.signIn(
          email: email,
          password: _passwordController.text,
        );
        await _finishWithCredential(credential);
      }
    } on Object catch (error) {
      _showError(error);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final credential = await ref.read(authServiceProvider).signInWithGoogle();
      if (credential != null) {
        await _finishWithCredential(credential);
      }
    } on Object catch (error, stackTrace) {
      // Point A2 : trace complète de l'exception Google/Firebase sur mobile.
      debugPrint('[Connexion Google] $error\n$stackTrace');
      _showError(error);
    } finally {
      _setLoading(false);
    }
  }

  /// Creates or updates the shared UserProfile document after any login
  /// method (e-mail, registration or Google).
  Future<void> _finishWithCredential(UserCredential credential) async {
    final user = credential.user;
    if (user == null) {
      throw StateError('Connexion réussie mais utilisateur introuvable.');
    }
    final firestore = ref.read(firestoreServiceProvider);
    final existing = await firestore.getUserProfile(user.uid);
    final defaultName =
        user.displayName ?? user.email?.split('@').first ?? 'Utilisateur';

    if (existing == null) {
      // Point 5 : premier doc totalement vide (seules les identités Firebase
      // sont conservées) avec createdAt = serverTimestamp().
      await firestore.createEmptyProfile(
        uid: user.uid,
        displayName: defaultName,
        email: user.email,
        // Nouveau compte Google : on conserve la photo fournie par Google.
        // Pour une inscription e-mail/mot de passe, la valeur reste null.
        photoUrl: user.photoURL,
      );
    } else {
      await firestore.saveUserProfile(
        existing.copyWith(
          name: existing.name.isEmpty ? defaultName : existing.name,
          email: user.email ?? existing.email,
          photoUrl: user.photoURL ?? existing.photoUrl,
        ),
      );
    }

    if (!mounted) {
      return;
    }
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final isLogin = widget.mode == _AuthMode.login;
    final isRegister = widget.mode == _AuthMode.register;
    final isForgot = widget.mode == _AuthMode.forgotPassword;

    final heading = switch (widget.mode) {
      _AuthMode.login => 'Bon retour !',
      _AuthMode.register => 'Créer un compte',
      _AuthMode.forgotPassword => 'Réinitialiser le mot de passe',
    };
    final subheading = switch (widget.mode) {
      _AuthMode.login => 'Connectez-vous pour retrouver vos recettes.',
      _AuthMode.register =>
        'Quelques infos et vos recettes personnalisées sont prêtes.',
      _AuthMode.forgotPassword =>
        'Entrez votre e-mail : nous vous envoyons un lien de réinitialisation.',
    };
    final submitLabel = switch (widget.mode) {
      _AuthMode.login => 'Se connecter',
      _AuthMode.register => 'Créer mon compte',
      _AuthMode.forgotPassword => 'Envoyer le lien',
    };

    // Maquette : la connexion démarre sous le bandeau photo (28 px), les
    // autres écrans sous la barre d'état (56 px) avec un bouton retour.
    final padding = isLogin
        ? const EdgeInsets.fromLTRB(24, 28, 24, 17)
        : const EdgeInsets.fromLTRB(24, 56, 24, 21);
    final fieldGap = isRegister ? 14.0 : 16.0;

    return Form(
      key: _formKey,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!isLogin) ...<Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: _BackButton(
                  onPressed: () => widget.onModeChanged(_AuthMode.login),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(heading, style: _headingStyle),
            const SizedBox(height: 6),
            Text(
              subheading,
              style: AppTextStyles.body.copyWith(
                height: 1.35,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: isRegister ? 16 : fieldGap),
            if (isRegister) ...<Widget>[
              _AuthField(
                controller: _nameController,
                label: 'Nom complet',
                hintText: 'Votre nom complet',
                textInputAction: TextInputAction.next,
                showValidMark: true,
                validator: (value) => AuthValidators.required(value, 'Le nom'),
              ),
              SizedBox(height: fieldGap),
            ],
            _AuthField(
              controller: _emailController,
              label: 'E-mail',
              hintText: 'vous@exemple.com',
              prefixIcon: isRegister ? null : Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              showValidMark: isRegister,
              validator: AuthValidators.email,
            ),
            if (!isForgot) ...<Widget>[
              SizedBox(height: fieldGap),
              _AuthField(
                controller: _passwordController,
                label: 'Mot de passe',
                hintText: 'Au moins 6 caractères',
                prefixIcon: isRegister ? null : Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                textInputAction: isRegister
                    ? TextInputAction.next
                    : TextInputAction.done,
                validator: AuthValidators.password,
                onChanged: isRegister ? (_) => setState(() {}) : null,
                suffix: isRegister
                    ? null
                    : _VisibilityToggle(
                        obscured: _obscurePassword,
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                footer: isRegister
                    ? _StrengthMeter(password: _passwordController.text)
                    : null,
              ),
            ],
            if (isRegister) ...<Widget>[
              SizedBox(height: fieldGap),
              _AuthField(
                controller: _confirmController,
                label: 'Confirmer le mot de passe',
                hintText: 'Répétez le mot de passe',
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                validator: (value) => AuthValidators.confirmation(
                  value,
                  _passwordController.text,
                ),
              ),
              SizedBox(height: fieldGap),
              _TermsRow(
                accepted: _acceptedTerms,
                showError: _termsError,
                onChanged: (value) => setState(() {
                  _acceptedTerms = value;
                  _termsError = false;
                }),
              ),
            ],
            if (isLogin) ...<Widget>[
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      widget.onModeChanged(_AuthMode.forgotPassword),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.tonalText,
                    minimumSize: const Size(0, 24),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Mot de passe oublié ?',
                    style: AppTextStyles.buttonSmall.copyWith(
                      color: AppColors.tonalText,
                    ),
                  ),
                ),
              ),
            ],
            if (_errorMessage != null) ...<Widget>[
              SizedBox(height: fieldGap),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.error),
                ),
                child: Text(
                  _errorMessage!,
                  style: AppTextStyles.caption.copyWith(color: AppColors.error),
                ),
              ),
            ],
            if (_infoMessage != null) ...<Widget>[
              SizedBox(height: fieldGap),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _infoMessage!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
            SizedBox(height: fieldGap),
            _SubmitButton(
              label: submitLabel,
              isLoading: _isLoading,
              onPressed: _submit,
            ),
            if (!isForgot) ...<Widget>[
              SizedBox(height: fieldGap),
              const _OrDivider(),
              SizedBox(height: fieldGap),
              _GoogleButton(
                label: isRegister
                    ? 'S’inscrire avec Google'
                    : 'Continuer avec Google',
                onPressed: _isLoading ? null : _signInWithGoogle,
              ),
            ],
            if (isLogin) const Spacer() else const SizedBox(height: 5),
            _ModeFooter(
              prompt: switch (widget.mode) {
                _AuthMode.login => 'Pas encore de compte ? ',
                _AuthMode.register => 'Déjà inscrit ? ',
                _AuthMode.forgotPassword => 'Vous vous souvenez ? ',
              },
              action: switch (widget.mode) {
                _AuthMode.login => 'Créer un compte',
                _AuthMode.register => 'Se connecter',
                _AuthMode.forgotPassword => 'Se connecter',
              },
              onPressed: () => widget.onModeChanged(
                isLogin ? _AuthMode.register : _AuthMode.login,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

TextStyle get _headingStyle => AppTextStyles.titleLarge.copyWith(
  letterSpacing: 0,
  color: AppColors.textPrimary,
);

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Retour',
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              Icons.chevron_left_rounded,
              size: 22,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Champ de saisie de la maquette : 52 px, rayon 14, anneau de focus vert,
/// coche de validation, état d'erreur avec icône et message sous le champ.
class _AuthField extends StatefulWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.validator,
    this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.prefixIcon,
    this.suffix,
    this.showValidMark = false,
    this.onChanged,
    this.footer,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final FormFieldValidator<String> validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool showValidMark;
  final ValueChanged<String>? onChanged;
  final Widget? footer;

  @override
  State<_AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<_AuthField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: (_) => widget.validator(widget.controller.text),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (state) {
        final hasError = state.hasError;
        final icon = widget.prefixIcon;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.label,
              style: AppTextStyles.buttonSmall.copyWith(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[
                _focusNode,
                widget.controller,
              ]),
              builder: (context, _) {
                final focused = _focusNode.hasFocus;
                final highlighted = focused || hasError;
                final isValid =
                    widget.showValidMark &&
                    !hasError &&
                    widget.controller.text.trim().isNotEmpty &&
                    widget.validator(widget.controller.text) == null;
                return Container(
                  height: 52,
                  padding: EdgeInsets.fromLTRB(
                    14,
                    0,
                    widget.suffix != null ? 6 : 14,
                    0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: hasError
                          ? AppColors.error
                          : (focused
                                ? AppColors.primary
                                : AppColors.outlineMuted),
                      width: highlighted ? 1.5 : 1,
                    ),
                    boxShadow: focused && !hasError
                        ? const <BoxShadow>[
                            BoxShadow(
                              color: AppColors.softGreen,
                              spreadRadius: 4,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (icon != null) ...<Widget>[
                        Icon(icon, size: 20, color: AppColors.greyIcon),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: TextField(
                          controller: widget.controller,
                          focusNode: _focusNode,
                          obscureText: widget.obscureText,
                          keyboardType: widget.keyboardType,
                          textInputAction: widget.textInputAction,
                          cursorColor: AppColors.primary,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          onChanged: (value) {
                            state.didChange(value);
                            widget.onChanged?.call(value);
                          },
                          decoration: InputDecoration(
                            isCollapsed: true,
                            hintText: widget.hintText,
                            hintStyle: AppTextStyles.body.copyWith(
                              color: AppColors.greyIcon,
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (isValid)
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.check_rounded,
                            size: 20,
                            semanticLabel: 'Valide',
                            color: AppColors.primary,
                          ),
                        ),
                      if (hasError && widget.suffix == null)
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.error_outline_rounded,
                            size: 20,
                            color: AppColors.error,
                          ),
                        ),
                      ?widget.suffix,
                    ],
                  ),
                );
              },
            ),
            if (widget.footer != null) ...<Widget>[
              const SizedBox(height: 10),
              widget.footer!,
            ],
            if (hasError) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                state.errorText!,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontSize: 12,
                  letterSpacing: 0,
                  color: AppColors.error,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _VisibilityToggle extends StatelessWidget {
  const _VisibilityToggle({required this.obscured, required this.onPressed});

  final bool obscured;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: obscured
          ? 'Afficher le mot de passe'
          : 'Masquer le mot de passe',
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      padding: EdgeInsets.zero,
      iconSize: 20,
      color: AppColors.textSecondary,
      onPressed: onPressed,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }
}

/// Jauge de robustesse (4 segments) + libellé, affichée à l'inscription.
class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter({required this.password});

  final String password;

  static int _score(String value) {
    if (value.isEmpty) {
      return 0;
    }
    var score = 0;
    if (value.length >= 8) {
      score++;
    }
    if (RegExp('[a-z]').hasMatch(value) && RegExp('[A-Z]').hasMatch(value)) {
      score++;
    }
    if (RegExp('[0-9]').hasMatch(value)) {
      score++;
    }
    if (value.length >= 12 || RegExp('[^A-Za-z0-9]').hasMatch(value)) {
      score++;
    }
    return score < 1 ? 1 : score;
  }

  @override
  Widget build(BuildContext context) {
    final score = _score(password);
    if (score == 0) {
      return const SizedBox.shrink();
    }
    final (label, barColor, textColor) = switch (score) {
      1 => ('Mot de passe faible', AppColors.error, AppColors.error),
      2 => ('Mot de passe moyen', AppColors.orangeAccent, AppColors.orangeText),
      3 => ('Mot de passe solide', AppColors.primary, AppColors.tonalText),
      _ => ('Mot de passe très solide', AppColors.primary, AppColors.tonalText),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: List<Widget>.generate(7, (i) {
            if (i.isOdd) {
              return const SizedBox(width: 6);
            }
            final active = i ~/ 2 < score;
            return Expanded(
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: active ? barColor : AppColors.chipBorder,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(
            fontSize: 12,
            letterSpacing: 0,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

class _TermsRow extends StatelessWidget {
  const _TermsRow({
    required this.accepted,
    required this.showError,
    required this.onChanged,
  });

  final bool accepted;
  final bool showError;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final base = AppTextStyles.body.copyWith(
      fontSize: 14,
      height: 1.45,
      color: AppColors.textSecondary,
    );
    final link = base.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.tonalText,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.tonalText,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InkWell(
          onTap: () => onChanged(!accepted),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: accepted,
                    onChanged: (value) => onChanged(value ?? false),
                    activeColor: AppColors.primary,
                    checkColor: AppColors.card,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: BorderSide(
                      color: showError
                          ? AppColors.error
                          : AppColors.textSecondary,
                      width: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: base,
                      children: <InlineSpan>[
                        const TextSpan(text: 'J’accepte les '),
                        TextSpan(text: 'conditions d’utilisation', style: link),
                        const TextSpan(text: ' et la '),
                        TextSpan(
                          text: 'politique de confidentialité',
                          style: link,
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showError) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            'Vous devez accepter les conditions pour continuer.',
            style: AppTextStyles.bodyMedium.copyWith(
              fontSize: 12,
              letterSpacing: 0,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.card,
          disabledBackgroundColor: AppColors.primary,
          disabledForegroundColor: AppColors.card,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.card,
                ),
              )
            : Text(
                label,
                style: AppTextStyles.button.copyWith(
                  fontSize: 16,
                  color: AppColors.card,
                ),
              ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: SizedBox(
        height: 1,
        child: ColoredBox(color: AppColors.outlineMuted),
      ),
    );
    return Row(
      children: <Widget>[
        line,
        const SizedBox(width: 12),
        Text(
          'ou',
          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        line,
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.card,
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.outlineMuted),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.textPrimary, width: 2),
              ),
              child: Text(
                'G',
                style: AppTextStyles.body.copyWith(
                  fontSize: 13,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.button.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeFooter extends StatelessWidget {
  const _ModeFooter({
    required this.prompt,
    required this.action,
    required this.onPressed,
  });

  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final base = AppTextStyles.body.copyWith(
      fontSize: 14,
      color: AppColors.textSecondary,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(prompt, style: base),
            InkWell(
              onTap: onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  action,
                  style: AppTextStyles.buttonSmall.copyWith(
                    color: AppColors.tonalText,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
