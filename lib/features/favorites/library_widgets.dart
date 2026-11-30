import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';

/// Onglets de la bibliothèque (« Favoris · n » / « Collections · n »),
/// partagés par les écrans Favoris et Collections.
class LibraryTabs extends StatelessWidget {
  const LibraryTabs({
    required this.favoritesCount,
    required this.collectionsCount,
    required this.collectionsSelected,
    super.key,
  });

  final int favoritesCount;
  final int collectionsCount;
  final bool collectionsSelected;

  void _go(BuildContext context, String path) {
    GoRouter.maybeOf(context)?.go(path);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _LibraryTab(
              label: 'Favoris · $favoritesCount',
              selected: !collectionsSelected,
              onTap: collectionsSelected
                  ? () => _go(context, '/favorites')
                  : null,
            ),
          ),
          Expanded(
            child: _LibraryTab(
              label: 'Collections · $collectionsCount',
              selected: collectionsSelected,
              onTap: collectionsSelected
                  ? null
                  : () => _go(context, '/collections'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryTab extends StatelessWidget {
  const _LibraryTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                label,
                style: AppTextStyles.buttonSmall.copyWith(
                  color: selected ? AppColors.card : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Image de recette (réseau ou data-URI) avec repli neutre.
class LibraryImage extends StatelessWidget {
  const LibraryImage({required this.imageUrl, super.key});

  final String imageUrl;

  ImageProvider? _provider() {
    final url = imageUrl.trim();
    if (url.isEmpty) {
      return null;
    }
    if (url.startsWith('data:')) {
      final comma = url.indexOf(',');
      if (comma == -1) {
        return null;
      }
      try {
        return MemoryImage(base64Decode(url.substring(comma + 1)));
      } on Object {
        return null;
      }
    }
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return NetworkImage(url);
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider();
    const placeholder = ColoredBox(color: AppColors.softGreen);
    if (provider == null) {
      return placeholder;
    }
    return Image(
      image: provider,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}
