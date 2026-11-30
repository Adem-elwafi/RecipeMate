import 'package:flutter/material.dart';
import 'package:recipemate/core/router/app_router.dart';
import 'package:recipemate/core/theme/app_colors.dart';

/// 5-item bottom navigation bar for RecipeMate.
/// Material 3 NavigationBar with softGreen pill indicator.
///
/// The selected index follows the current location (`location`), so the bar
/// always reflects the page the user is accessing, even when the shell has
/// not finished switching branches yet.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    required this.currentIndex,
    required this.onTap,
    this.location,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Current route location, e.g. `/explore`.
  final String? location;

  /// The index of the page the user is currently accessing.
  int get selectedIndex {
    final currentLocation = location;
    if (currentLocation != null) {
      final index = appShellPaths.indexOf(currentLocation);
      if (index != -1) return index;
    }
    return currentIndex;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: isDark ? colors.outlineVariant : AppColors.navBorder,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onTap,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.primaryContainer,
        indicatorShape: const StadiumBorder(),
        destinations: _destinations,
      ),
    );
  }

  static const List<NavigationDestination> _destinations =
      <NavigationDestination>[
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Accueil',
        ),
        NavigationDestination(
          icon: Icon(Icons.search_rounded),
          selectedIcon: Icon(Icons.search_rounded),
          label: 'Explorer',
        ),
        NavigationDestination(
          icon: Icon(Icons.kitchen_outlined),
          selectedIcon: Icon(Icons.kitchen_rounded),
          label: 'Mon frigo',
        ),
        NavigationDestination(
          icon: Icon(Icons.auto_awesome_outlined),
          selectedIcon: Icon(Icons.auto_awesome_rounded),
          label: 'Recettes IA',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profil',
        ),
      ];
}
