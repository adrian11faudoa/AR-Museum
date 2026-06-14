import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class ScaffoldWithNavBar extends StatelessWidget {
  final StatefulNavigationShell shell;
  const ScaffoldWithNavBar({super.key, required this.shell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: shell.goBranch,
        destinations: const [
          NavigationDestination(
            icon:          Icon(Icons.explore_outlined),
            selectedIcon:  Icon(Icons.explore_rounded),
            label:         'Explore',
          ),
          NavigationDestination(
            icon:          Icon(Icons.map_outlined),
            selectedIcon:  Icon(Icons.map_rounded),
            label:         'Map',
          ),
          NavigationDestination(
            icon:          Icon(Icons.collections_bookmark_outlined),
            selectedIcon:  Icon(Icons.collections_bookmark_rounded),
            label:         'Collection',
          ),
          NavigationDestination(
            icon:          Icon(Icons.settings_outlined),
            selectedIcon:  Icon(Icons.settings_rounded),
            label:         'Settings',
          ),
        ],
      ),
    );
  }
}
