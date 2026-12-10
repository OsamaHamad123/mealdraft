import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/breakpoints.dart';

typedef _Tab = ({String label, IconData icon, IconData selected});

/// Bottom bar on phones, side rail on wider screens.
class AppShell extends StatelessWidget {
  const new({required this.shell, super.key});

  final StatefulNavigationShell shell;

  static const List<_Tab> _tabs = [
    (label: 'Today', icon: Icons.circle_outlined, selected: Icons.circle),
    (
      label: 'History',
      icon: Icons.calendar_today_outlined,
      selected: Icons.calendar_today,
    ),
    (
      label: 'Chat',
      icon: Icons.chat_bubble_outline,
      selected: Icons.chat_bubble,
    ),
    (label: 'About', icon: Icons.info_outline, selected: Icons.info),
  ];

  void _select(int index) {
    // Tapping the open tab again returns to its first page.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (width < Breakpoints.rail) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: _select,
          destinations: [
            for (final tab in _tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selected),
                label: tab.label,
              ),
          ],
        ),
      );
    }

    final extended = width >= Breakpoints.desktop;
    final theme = Theme.of(context);
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: extended,
            minExtendedWidth: 208,
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _select,
            leading: Container(
              width: extended ? 208 : null,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: Text(
                extended ? 'Mealdraft' : 'Md',
                semanticsLabel: 'Mealdraft',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            destinations: [
              for (final tab in _tabs)
                NavigationRailDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selected),
                  label: Text(tab.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ],
      ),
    );
  }
}
