import 'package:flutter/material.dart';

import 'package:project_prm/ui/routes/app_routes.dart';

/// Wraps the main application shell with responsive navigation and global actions.
class AdminScaffold extends StatelessWidget {
  const AdminScaffold({
    super.key,
    required this.currentRoute,
    required this.onNavigate,
    required this.onToggleTheme,
    required this.themeMode,
    required this.isOnline,
    required this.child,
  });

  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback onToggleTheme;
  final ThemeMode themeMode;
  final bool isOnline;
  final Widget child;

  @override
  /// Builds a responsive shell that uses a drawer on mobile and a rail on wide layouts.
  Widget build(BuildContext context) {
    final List<_AdminDestination> destinations = <_AdminDestination>[
      const _AdminDestination(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        route: AppRoutes.dashboard,
      ),
      const _AdminDestination(
        label: 'Products',
        icon: Icons.inventory_2_outlined,
        route: AppRoutes.products,
      ),
      const _AdminDestination(
        label: 'Orders',
        icon: Icons.receipt_long_outlined,
        route: AppRoutes.orders,
      ),
      const _AdminDestination(
        label: 'Users',
        icon: Icons.group_outlined,
        route: AppRoutes.users,
      ),
      const _AdminDestination(
        label: 'Analytics',
        icon: Icons.bar_chart_outlined,
        route: AppRoutes.analytics,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool useRail = constraints.maxWidth >= 960;
        return Scaffold(
          drawer: useRail
              ? null
              : Drawer(
                  child: ListView(
                    children: destinations.map((_AdminDestination destination) {
                      return ListTile(
                        selected: currentRoute == destination.route,
                        leading: Icon(destination.icon),
                        title: Text(destination.label),
                        onTap: () {
                          Navigator.of(context).pop();
                          onNavigate(destination.route);
                        },
                      );
                    }).toList(),
                  ),
                ),
          appBar: AppBar(
            title: const Text('PRM Admin Commerce'),
            actions: <Widget>[
              Chip(
                label: Text(isOnline ? 'Online' : 'Offline'),
                avatar: Icon(isOnline ? Icons.wifi : Icons.wifi_off, size: 18),
              ),
              const SizedBox(width: 8),
              Chip(
                label: const Text('SQLite only'),
                avatar: const Icon(Icons.sd_storage_outlined, size: 18),
              ),
              IconButton(
                tooltip: 'Toggle theme',
                onPressed: onToggleTheme,
                icon: Icon(
                  themeMode == ThemeMode.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
          body: Row(
            children: <Widget>[
              if (useRail)
                NavigationRail(
                  selectedIndex: destinations
                      .indexWhere(
                        (_AdminDestination item) => item.route == currentRoute,
                      )
                      .clamp(0, destinations.length - 1),
                  onDestinationSelected: (int index) =>
                      onNavigate(destinations[index].route),
                  extended: constraints.maxWidth >= 1240,
                  destinations: destinations.map((
                    _AdminDestination destination,
                  ) {
                    return NavigationRailDestination(
                      icon: Icon(destination.icon),
                      label: Text(destination.label),
                    );
                  }).toList(),
                ),
              Expanded(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AdminDestination {
  const _AdminDestination({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;
}
