import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:recipemate/core/models/user_profile.dart';
import 'package:recipemate/core/providers/app_providers.dart';
import 'package:recipemate/core/providers/theme_provider.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';
import 'package:recipemate/core/utils/allergy_labels.dart';
import 'package:recipemate/shared/widgets/app_snack_bar.dart';
import 'package:recipemate/shared/widgets/app_text_field.dart';
import 'package:recipemate/shared/widgets/dashed_border.dart';

/// Écran Profil (Farah) — aligné sur `11 · Profil & réglages` de RecipeMate.html.
///
/// Aucune valeur inventée : les champs vides affichent « — » ou « Non renseigné ».
/// La sécurité et le mot de passe restent dans Paramètres.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isUploadingPhoto = false;

  ImageProvider? _getProfileImageProvider(String? photoUrl) {
    if (photoUrl == null || photoUrl.isEmpty) {
      return null;
    }
    if (photoUrl.startsWith('data:')) {
      try {
        final commaIndex = photoUrl.indexOf(',');
        if (commaIndex != -1) {
          final bytes = base64Decode(photoUrl.substring(commaIndex + 1));
          return MemoryImage(bytes);
        }
      } on Object {
        // Image invalide : on retombe sur l'avatar par défaut.
      }
    }
    return NetworkImage(photoUrl);
  }

  Future<void> _changePhoto(UserProfile profile) async {
    try {
      final picked = await ref
          .read(storageServiceProvider)
          .pickImage(ImageSource.gallery);
      if (picked == null || !mounted) {
        return;
      }
      if (mounted) {
        setState(() => _isUploadingPhoto = true);
      }
      final url = await ref
          .read(storageServiceProvider)
          .uploadProfileImage(file: picked, uid: profile.id);
      // Chaque sauvegarde écrit réellement dans Firestore.
      await ref
          .read(firestoreServiceProvider)
          .saveUserProfile(profile.copyWith(photoUrl: url));
      _showMessage('Photo de profil mise à jour avec succès.');
    } on Object catch (error) {
      _showMessage('Envoi de la photo impossible. Réessayez. ($error)');
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  /// Sauvegarde rapide d'un profil modifié depuis les chips de l'écran.
  Future<void> _saveProfile(UserProfile updated) async {
    try {
      await ref.read(firestoreServiceProvider).saveUserProfile(updated);
    } on Object catch (error) {
      _showMessage('Mise à jour impossible. Réessayez. ($error)');
    }
  }

  void _showEditProfileSheet(BuildContext context, UserProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        key: const Key('edit_profile_sheet'),
        child: _EditProfileForm(profile: profile),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    AppSnackBar.show(context, message);
  }

  Future<void> _signOut() async {
    await ref.read(authServiceProvider).signOut();
    if (mounted) {
      context.go('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Seul l'uid est nécessaire ; cela rend l'écran testable sans Firebase.
    final uid = ref.watch(currentUidProvider);
    if (uid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mon profil')),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        body: Center(
          child: ElevatedButton(
            onPressed: () => context.go('/auth'),
            child: const Text('Se connecter'),
          ),
        ),
      );
    }

    final profileAsync = ref.watch(userProfileProvider(uid));
    final favoriteIdsAsync = ref.watch(favoriteIdsProvider(uid));
    final userRecipesAsync = ref.watch(userRecipesProvider(uid));

    final favoritesCount = favoriteIdsAsync.value?.length ?? 0;
    final recipesCount = userRecipesAsync.value?.length ?? 0;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) =>
            const Center(child: Text('Impossible de charger le profil.')),
        data: (profile) {
          if (profile == null) {
            return const Center(
              child: Text('Profil introuvable. Reconnectez-vous.'),
            );
          }
          return _ProfileContent(
            profile: profile,
            favoritesCount: favoritesCount,
            recipesCount: recipesCount,
            imageProvider: _getProfileImageProvider(profile.photoUrl),
            isUploadingPhoto: _isUploadingPhoto,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
            onEdit: () => _showEditProfileSheet(context, profile),
            onPhoto: () => _changePhoto(profile),
            onProfileChanged: _saveProfile,
            onSignOut: _signOut,
            // Pages secondaires : push pour que la flèche retour ramène au Profil.
            onSettings: () => context.push('/settings'),
            onReminders: () => context.push('/reminders'),
            onFavorites: () => context.push('/favorites'),
            onCollections: () => context.push('/collections'),
            onAddRecipe: () => context.push('/add-recipe'),
          );
        },
      ),
    );
  }
}

class _ProfileContent extends ConsumerWidget {
  const _ProfileContent({
    required this.profile,
    required this.favoritesCount,
    required this.recipesCount,
    required this.imageProvider,
    required this.isUploadingPhoto,
    required this.onBack,
    required this.onEdit,
    required this.onPhoto,
    required this.onProfileChanged,
    required this.onSignOut,
    required this.onSettings,
    required this.onReminders,
    required this.onFavorites,
    required this.onCollections,
    required this.onAddRecipe,
  });

  static const List<String> _goals = <String>[
    'Perte de poids',
    'Maintien',
    'Prise de poids',
  ];

  static const List<String> _dietOptions = <String>[
    'Végétarien',
    'Vegan',
    'Sans gluten',
    'Keto',
    'Méditerranéen',
    'Halal',
  ];

  final UserProfile profile;
  final int favoritesCount;
  final int recipesCount;
  final ImageProvider? imageProvider;
  final bool isUploadingPhoto;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onPhoto;
  final ValueChanged<UserProfile> onProfileChanged;
  final VoidCallback onSignOut;
  final VoidCallback onSettings;
  final VoidCallback onReminders;
  final VoidCallback onFavorites;
  final VoidCallback onCollections;
  final VoidCallback onAddRecipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final dietOptions = <String>{..._dietOptions, ...profile.diets};

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ProfileHeader(
            profile: profile,
            imageProvider: imageProvider,
            isUploadingPhoto: isUploadingPhoto,
            onBack: onBack,
            onEdit: onEdit,
            onPhoto: onPhoto,
          ),
          // Le corps remonte de 44 px sous l'en-tête (margin-top:-44px du HTML).
          Transform.translate(
            offset: const Offset(0, -44),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _StatsCard(profile: profile),
                  const SizedBox(height: 18),
                  _SectionCard(
                    title: 'Objectif',
                    child: _SegmentedChoice(
                      options: _goals,
                      selected: profile.goal,
                      height: 44,
                      onSelected: (goal) =>
                          onProfileChanged(profile.copyWith(goal: goal)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SectionCard(
                    title: 'Préférences alimentaires',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final diet in dietOptions)
                          _DietChip(
                            label: diet,
                            selected: profile.diets.contains(diet),
                            onTap: () {
                              final diets = List<String>.from(profile.diets);
                              if (!diets.remove(diet)) {
                                diets.add(diet);
                              }
                              onProfileChanged(profile.copyWith(diets: diets));
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SectionCard(
                    title: 'Allergies & ingrédients exclus',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final allergy in profile.allergies)
                          _RemovableChip(
                            label: allergy,
                            onRemove: () => onProfileChanged(
                              profile.copyWith(
                                allergies: profile.allergies
                                    .where((a) => a != allergy)
                                    .toList(growable: false),
                              ),
                            ),
                          ),
                        for (final item in profile.excludedIngredients)
                          _RemovableChip(
                            label: item,
                            onRemove: () => onProfileChanged(
                              profile.copyWith(
                                excludedIngredients: profile.excludedIngredients
                                    .where((e) => e != item)
                                    .toList(growable: false),
                              ),
                            ),
                          ),
                        // Ouvre l'éditeur complet (diets / allergies / exclus).
                        InkWell(
                          key: const Key('profile_add_allergy_button'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: onEdit,
                          child: DashedBorder(
                            color: AppColors.chipBorder,
                            child: SizedBox(
                              height: 36,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                    '+ Ajouter',
                                    style: AppTextStyles.buttonSmall.copyWith(
                                      fontSize: 13,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _NutritionGoalsCard(profile: profile),
                  const SizedBox(height: 18),
                  // Raccourcis conservés (Favoris, Collections, Ajouter,
                  // Rappels, Paramètres) dans une carte de lignes identique.
                  _RowsCard(
                    children: <Widget>[
                      _NavRow(
                        icon: Icons.favorite_border_rounded,
                        title: 'Mes favoris',
                        trailingText: '$favoritesCount',
                        onTap: onFavorites,
                      ),
                      _NavRow(
                        icon: Icons.folder_outlined,
                        title: 'Mes collections',
                        onTap: onCollections,
                      ),
                      _NavRow(
                        icon: Icons.add_circle_outline_rounded,
                        title: 'Ajouter une recette',
                        trailingText: '$recipesCount',
                        onTap: onAddRecipe,
                      ),
                      _NavRow(
                        icon: Icons.alarm_outlined,
                        title: 'Mes rappels',
                        onTap: onReminders,
                      ),
                      _NavRow(
                        icon: Icons.settings_outlined,
                        title: 'Paramètres',
                        onTap: onSettings,
                        isLast: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _RowsCard(
                    children: <Widget>[
                      const _NavRow(
                        icon: Icons.language_rounded,
                        title: 'Langue',
                        trailingText: 'Français',
                      ),
                      _SwitchRow(
                        icon: Icons.dark_mode_outlined,
                        title: 'Thème sombre',
                        value: isDark,
                        onChanged: (value) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(
                              value ? ThemeMode.dark : ThemeMode.light,
                            ),
                      ),
                      _SwitchRow(
                        icon: Icons.notifications_none_rounded,
                        title: 'Notifications',
                        value: true,
                        onChanged: (_) => onReminders(),
                      ),
                      _NavRow(
                        icon: Icons.shield_outlined,
                        title: 'Politique de confidentialité',
                        onTap: onSettings,
                      ),
                      _NavRow(
                        icon: Icons.logout_rounded,
                        title: 'Se déconnecter',
                        showChevron: false,
                        onTap: onSignOut,
                      ),
                      _NavRow(
                        icon: Icons.delete_outline_rounded,
                        title: 'Supprimer mon compte',
                        destructive: true,
                        showChevron: false,
                        // La suppression sécurisée vit dans Paramètres.
                        onTap: onSettings,
                        isLast: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'RecipeMate propose des repères nutritionnels indicatifs '
                    'et ne remplace pas l’avis d’un professionnel de santé.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.badge.copyWith(
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// En-tête vert : retour, titre, avatar + identité, bouton « Modifier le profil ».
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.profile,
    required this.imageProvider,
    required this.isUploadingPhoto,
    required this.onBack,
    required this.onEdit,
    required this.onPhoto,
  });

  final UserProfile profile;
  final ImageProvider? imageProvider;
  final bool isUploadingPhoto;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    final name = _valueOrPlaceholder(profile.name);
    final email = _valueOrPlaceholder(profile.email);
    final initials = _initials(profile.name.isNotEmpty ? profile.name : email);
    final topPadding = MediaQuery.paddingOf(context).top;
    final initialsText = Text(
      initials,
      style: AppTextStyles.title.copyWith(
        fontSize: 26,
        color: AppColors.textPrimary,
      ),
    );

    return Container(
      key: const Key('profile_header'),
      padding: EdgeInsets.fromLTRB(
        20,
        topPadding > 52 ? topPadding : 52,
        20,
        70,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Tooltip(
                message: 'Retour',
                child: Material(
                  color: AppColors.cream.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: const Key('profile_back_button'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: onBack,
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.chevron_left_rounded,
                        size: 26,
                        color: AppColors.card,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                'Mon profil',
                style: AppTextStyles.subtitle.copyWith(color: AppColors.card),
              ),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.cream,
                    ),
                    child: ClipOval(
                      child: ColoredBox(
                        color: AppColors.sage,
                        child: Center(
                          child: imageProvider == null
                              ? initialsText
                              : SizedBox.expand(
                                  child: Image(
                                    image: imageProvider!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        Center(child: initialsText),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -2,
                    child: GestureDetector(
                      key: const Key('profile_photo_button'),
                      onTap: isUploadingPhoto ? null : onPhoto,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: AppColors.cream,
                          shape: BoxShape.circle,
                        ),
                        child: isUploadingPhoto
                            ? const Padding(
                                padding: EdgeInsets.all(7),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.tonalText,
                                ),
                              )
                            : const Icon(
                                Icons.photo_camera_outlined,
                                size: 14,
                                color: AppColors.tonalText,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.subtitle.copyWith(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppColors.card,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 14,
                        color: AppColors.softGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            key: const Key('edit_profile_button'),
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: Text(
              'Modifier le profil',
              style: AppTextStyles.buttonSmall.copyWith(color: AppColors.card),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.card,
              side: BorderSide(
                color: AppColors.cream.withValues(alpha: 0.5),
                width: 1.5,
              ),
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _initials(String value) {
  final parts = value.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) {
    return '?';
  }
  return parts
      .take(2)
      .map((part) => part.characters.first.toUpperCase())
      .join();
}

String _valueOrPlaceholder(String? value) =>
    value == null || value.trim().isEmpty ? 'Non renseigné' : value;

String _num(num? value) {
  if (value == null) {
    return '—';
  }
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1);
}

/// Espace fin insécable comme séparateur de milliers (« 2 000 »).
String _thousands(num? value) {
  if (value == null) {
    return '—';
  }
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(' ');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 26,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            Expanded(
              child: _Stat(label: 'Âge', value: _num(profile.age), unit: 'ans'),
            ),
            Expanded(
              child: _Stat(
                label: 'Poids',
                value: _num(profile.weight),
                unit: 'kg',
                divider: true,
              ),
            ),
            Expanded(
              child: _Stat(
                label: 'Taille',
                value: _num(profile.height),
                unit: 'cm',
                divider: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.unit,
    this.divider = false,
  });

  final String label;
  final String value;
  final String unit;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: divider
            ? const Border(left: BorderSide(color: AppColors.dividerLight))
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            label,
            style: AppTextStyles.badge.copyWith(
              fontWeight: FontWeight.w400,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              text: value,
              style: AppTextStyles.title.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
              children: <InlineSpan>[
                if (value != '—')
                  TextSpan(
                    text: ' $unit',
                    style: AppTextStyles.badge.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface,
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: Text(
                  title,
                  style: AppTextStyles.subtitle.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              if (trailing != null)
                Text(
                  trailing!,
                  style: AppTextStyles.badge.copyWith(
                    fontWeight: FontWeight.w400,
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Contrôle segmenté (Perte de poids / Maintien / Prise de poids).
class _SegmentedChoice extends StatelessWidget {
  const _SegmentedChoice({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.height = 44,
  });

  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < options.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(options[i]),
                child: Container(
                  height: height,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: options[i] == selected
                        ? colors.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: options[i] == selected
                        ? const <BoxShadow>[
                            BoxShadow(
                              color: AppColors.border,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    options[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.buttonSmall.copyWith(
                      fontSize: 13,
                      color: options[i] == selected
                          ? AppColors.tonalText
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DietChip extends StatelessWidget {
  const _DietChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : colors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.chipBorder,
          ),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: AppTextStyles.buttonSmall.copyWith(
              fontSize: 13,
              color: selected ? AppColors.card : colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  const _RemovableChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 12, right: 4),
      decoration: BoxDecoration(
        color: AppColors.favoriteBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: AppTextStyles.buttonSmall.copyWith(
              fontSize: 13,
              color: AppColors.allergenText,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 30,
              height: 30,
              child: Icon(
                Icons.close_rounded,
                size: 14,
                color: AppColors.orangeText,
                semanticLabel: 'Retirer',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NutritionGoalsCard extends StatelessWidget {
  const _NutritionGoalsCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Objectifs nutritionnels',
      trailing: 'par jour',
      child: Column(
        children: <Widget>[
          _MacroRow(
            label: 'Calories',
            color: AppColors.primary,
            value: _thousands(profile.calorieGoal),
            unit: 'kcal',
          ),
          const SizedBox(height: 14),
          _MacroRow(
            label: 'Protéines',
            color: AppColors.sage,
            value: _thousands(profile.proteinGoal),
            unit: 'g',
          ),
          const SizedBox(height: 14),
          _MacroRow(
            label: 'Glucides',
            color: AppColors.orangeAccent,
            value: _thousands(profile.carbsGoal),
            unit: 'g',
          ),
          const SizedBox(height: 14),
          _MacroRow(
            label: 'Lipides',
            color: AppColors.greyIcon,
            value: _thousands(profile.fatGoal),
            unit: 'g',
          ),
        ],
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  const _MacroRow({
    required this.label,
    required this.color,
    required this.value,
    required this.unit,
  });

  final String label;
  final Color color;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        Container(
          width: 10,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.button.copyWith(color: colors.onSurface),
          ),
        ),
        Container(
          height: 40,
          constraints: const BoxConstraints(minWidth: 96),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              Text(
                value,
                style: AppTextStyles.buttonSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              if (value != '—') ...<Widget>[
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: AppTextStyles.buttonSmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Carte blanche contenant des lignes de réglage séparées par un filet fin.
class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(children: children),
    );
  }
}

class _RowShell extends StatelessWidget {
  const _RowShell({required this.child, this.onTap, this.isLast = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(bottom: BorderSide(color: colors.outlineVariant)),
        ),
        child: child,
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    this.trailingText,
    this.onTap,
    this.showChevron = true,
    this.destructive = false,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback? onTap;
  final bool showChevron;
  final bool destructive;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textColor = destructive ? AppColors.error : colors.onSurface;
    return _RowShell(
      onTap: onTap,
      isLast: isLast,
      child: Row(
        children: <Widget>[
          Icon(
            icon,
            size: 20,
            color: destructive ? AppColors.error : colors.onSurfaceVariant,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style:
                  (destructive
                          ? AppTextStyles.button
                          : AppTextStyles.bodyMedium)
                      .copyWith(color: textColor),
            ),
          ),
          if (trailingText != null) ...<Widget>[
            Text(
              trailingText!,
              style: AppTextStyles.buttonSmall.copyWith(
                fontWeight: FontWeight.w400,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (showChevron)
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.greyIcon,
            ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _RowShell(
      onTap: () => onChanged(!value),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: colors.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.bodyMedium.copyWith(color: colors.onSurface),
            ),
          ),
          _PillSwitch(value: value),
        ],
      ),
    );
  }
}

/// Interrupteur 52×32 de la maquette (piste #D9D4C6 / vert, pouce blanc 24).
class _PillSwitch extends StatelessWidget {
  const _PillSwitch({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 52,
      height: 32,
      decoration: BoxDecoration(
        color: value ? AppColors.primary : AppColors.sheetHandle,
        borderRadius: BorderRadius.circular(16),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 160),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.all(4),
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.card,
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.border,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Point 6 : formulaire clair, sections et unités, validation numérique.
class _EditProfileForm extends ConsumerStatefulWidget {
  const _EditProfileForm({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  static const List<String> _dietSuggestions = <String>[
    'Healthy',
    'Végétarien',
    'Vegan',
    'Sans gluten',
    'Sans lactose',
    'Keto',
    'Riche en protéines',
    'Halal',
  ];

  static const List<String> _allergySuggestions = <String>[
    'Gluten',
    'Lait',
    'Œufs',
    'Arachides',
    'Fruits à coque',
    'Poisson',
    'Crustacés',
    'Soja',
    'Sésame',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  late final TextEditingController _ageController;
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _goalController;
  late final TextEditingController _excludedInputController;
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;

  late final Set<String> _selectedDiets;
  late final Set<String> _selectedAllergies;
  late final List<String> _excludedIngredients;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: profile.name);
    _bioController = TextEditingController(text: profile.bio);
    _ageController = TextEditingController(text: profile.age?.toString() ?? '');
    _weightController = TextEditingController(
      text: profile.weight?.toString() ?? '',
    );
    _heightController = TextEditingController(
      text: profile.height?.toString() ?? '',
    );
    _goalController = TextEditingController(text: profile.goal ?? '');
    _excludedInputController = TextEditingController();
    _caloriesController = TextEditingController(
      text: profile.calorieGoal?.toString() ?? '',
    );
    _proteinController = TextEditingController(
      text: profile.proteinGoal?.toString() ?? '',
    );
    _carbsController = TextEditingController(
      text: profile.carbsGoal?.toString() ?? '',
    );
    _fatController = TextEditingController(
      text: profile.fatGoal?.toString() ?? '',
    );
    _selectedDiets = Set<String>.from(profile.diets);
    _selectedAllergies = Set<String>.from(
      AllergyLabels.correctAll(profile.allergies),
    );
    _excludedIngredients = List<String>.from(
      AllergyLabels.correctAll(profile.excludedIngredients),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _goalController.dispose();
    _excludedInputController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  void _addExcludedIngredient() {
    final raw = _excludedInputController.text.trim();
    if (raw.isEmpty) {
      return;
    }
    final normalized = AllergyLabels.correct(raw);
    if (!_excludedIngredients.any(
      (item) => item.toLowerCase() == normalized.toLowerCase(),
    )) {
      setState(() => _excludedIngredients.add(normalized));
    }
    _excludedInputController.clear();
  }

  double? _parsePositive(String text) {
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    return value != null && value > 0 ? value : null;
  }

  String? _validatePositive(String? text, String label) {
    if (text == null || text.trim().isEmpty) {
      return null; // Champ facultatif : reste « Non renseigné ».
    }
    return _parsePositive(text) == null
        ? '$label doit être un nombre positif.'
        : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _addExcludedIngredient();
    setState(() => _isSaving = true);
    try {
      final updated = widget.profile.copyWith(
        name: _nameController.text.trim(),
        displayName: _nameController.text.trim(),
        bio: _bioController.text.trim(),
        age: int.tryParse(_ageController.text.trim()),
        weight: _parsePositive(_weightController.text),
        height: _parsePositive(_heightController.text),
        goal: _goalController.text.trim().isEmpty
            ? null
            : _goalController.text.trim(),
        diets: _selectedDiets.toList(growable: false),
        allergies: AllergyLabels.correctAll(_selectedAllergies),
        excludedIngredients: AllergyLabels.correctAll(_excludedIngredients),
        calorieGoal: _parsePositive(_caloriesController.text)?.toInt(),
        proteinGoal: _parsePositive(_proteinController.text),
        carbsGoal: _parsePositive(_carbsController.text),
        fatGoal: _parsePositive(_fatController.text),
      );
      // Point 5 : écriture réelle dans Firestore, pas seulement en local.
      await ref.read(firestoreServiceProvider).saveUserProfile(updated);
      if (mounted) {
        Navigator.of(context).pop();
        AppSnackBar.show(context, 'Profil mis à jour avec succès.');
      }
    } on Object catch (error, stackTrace) {
      debugPrint('[Profil] mise à jour impossible : $error\n$stackTrace');
      if (mounted) {
        AppSnackBar.show(context, 'Erreur lors de la mise à jour. Réessayez.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dietOptions = <String>{..._dietSuggestions, ..._selectedDiets};
    final allergyOptions = <String>{
      ..._allergySuggestions,
      ..._selectedAllergies,
    };

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('Modifier le profil', style: AppTextStyles.titleLarge),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Informations personnelles', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            AppTextField(
              controller: _nameController,
              labelText: 'Nom complet',
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Le nom est obligatoire.'
                  : null,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _bioController,
              labelText: 'Bio / Description',
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _ageController,
              labelText: 'Âge (années)',
              keyboardType: TextInputType.number,
              validator: (value) => _validatePositive(value, 'L’âge'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _weightController,
              labelText: 'Poids (kg)',
              keyboardType: TextInputType.number,
              validator: (value) => _validatePositive(value, 'Le poids'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _heightController,
              labelText: 'Taille (cm)',
              keyboardType: TextInputType.number,
              validator: (value) => _validatePositive(value, 'La taille'),
            ),
            const SizedBox(height: 20),
            Text('Régime alimentaire', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            AppTextField(
              controller: _goalController,
              labelText: 'Objectif alimentaire',
              hintText: 'Ex. Perte de poids',
            ),
            const SizedBox(height: 14),
            Text(
              'Régimes alimentaires',
              style: AppTextStyles.captionMedium.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final diet in dietOptions)
                  FilterChip(
                    label: Text(
                      diet,
                      style: AppTextStyles.caption.copyWith(
                        color: _selectedDiets.contains(diet)
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                    selected: _selectedDiets.contains(diet),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedDiets.add(diet);
                      } else {
                        _selectedDiets.remove(diet);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Allergies',
              style: AppTextStyles.captionMedium.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final allergy in allergyOptions)
                  FilterChip(
                    label: Text(
                      allergy,
                      style: AppTextStyles.caption.copyWith(
                        color: _selectedAllergies.contains(allergy)
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                    selected: _selectedAllergies.contains(allergy),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedAllergies.add(allergy);
                      } else {
                        _selectedAllergies.remove(allergy);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Ingrédients exclus',
              style: AppTextStyles.captionMedium.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: AppTextField(
                    controller: _excludedInputController,
                    hintText: 'Ex. Coriandre, champignons',
                    textInputAction: TextInputAction.done,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Ajouter un ingrédient exclu',
                  onPressed: _addExcludedIngredient,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (_excludedIngredients.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final item in _excludedIngredients)
                    InputChip(
                      label: Text(
                        item,
                        style: AppTextStyles.caption.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      onDeleted: () =>
                          setState(() => _excludedIngredients.remove(item)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text('Objectifs nutritionnels', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            AppTextField(
              controller: _caloriesController,
              labelText: 'Calories (kcal / jour)',
              keyboardType: TextInputType.number,
              validator: (value) => _validatePositive(value, 'Les calories'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _proteinController,
              labelText: 'Protéines (g)',
              keyboardType: TextInputType.number,
              validator: (value) => _validatePositive(value, 'Les protéines'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _carbsController,
              labelText: 'Glucides (g)',
              keyboardType: TextInputType.number,
              validator: (value) => _validatePositive(value, 'Les glucides'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _fatController,
              labelText: 'Lipides (g)',
              keyboardType: TextInputType.number,
              validator: (value) => _validatePositive(value, 'Les lipides'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _isSaving
                    ? 'Enregistrement...'
                    : 'Enregistrer les modifications',
                style: AppTextStyles.button.copyWith(color: colors.onPrimary),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
