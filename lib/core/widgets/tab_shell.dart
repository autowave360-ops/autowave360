import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'demo_frame.dart';

/// One destination in the bottom navigation.
class ShellTab {
  const ShellTab({required this.label, required this.icon, required this.selectedIcon, required this.page});

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

/// Bottom-navigation home for a role. Pages stay alive when you switch tabs,
/// so a half-typed AutoLearn question or a scrolled list isn't lost.
class TabShell extends StatelessWidget {
  const TabShell({super.key, required this.tabs, required this.index, required this.onSelected});

  final List<ShellTab> tabs;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DemoFrame(
        child: IndexedStack(index: index, children: [for (final t in tabs) t.page]),
      ),
      // A white bar with rounded top corners that sits softly on the page.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, -6))],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: onSelected,
            backgroundColor: Colors.transparent,
            destinations: [
              for (final t in tabs)
                NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: t.label),
            ],
          ),
        ),
      ),
    );
  }
}
