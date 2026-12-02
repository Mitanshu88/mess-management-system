import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../theme/app_theme.dart';
import 'confirm_dialog.dart';

class NavDestinationItem {
  const NavDestinationItem({
    required this.label,
    required this.route,
    required this.icon,
    this.superAdminOnly = false,
  });

  final String label;
  final String route;
  final IconData icon;
  final bool superAdminOnly;
}

const List<NavDestinationItem> armessDestinations = [
  NavDestinationItem(
    label: 'Dashboard',
    route: '/dashboard',
    icon: Icons.dashboard_outlined,
  ),
  NavDestinationItem(
    label: 'Members',
    route: '/members',
    icon: Icons.people_outline,
  ),
  NavDestinationItem(
    label: 'Guests',
    route: '/guests',
    icon: Icons.person_add_alt_1_outlined,
  ),
  NavDestinationItem(
    label: 'Attendance',
    route: '/attendance',
    icon: Icons.qr_code_scanner_outlined,
  ),
  NavDestinationItem(
    label: 'Kitchen',
    route: '/kitchen',
    icon: Icons.soup_kitchen_outlined,
  ),
  NavDestinationItem(
    label: 'Inventory',
    route: '/inventory',
    icon: Icons.inventory_2_outlined,
  ),
  NavDestinationItem(
    label: 'Bar',
    route: '/bar',
    icon: Icons.local_bar_outlined,
  ),
  NavDestinationItem(
    label: 'Billing',
    route: '/billing',
    icon: Icons.receipt_long_outlined,
  ),
  NavDestinationItem(
    label: 'Payments',
    route: '/payments',
    icon: Icons.payments_outlined,
  ),
  NavDestinationItem(
    label: 'Finance',
    route: '/finance',
    icon: Icons.account_balance_outlined,
  ),
  NavDestinationItem(
    label: 'Reports',
    route: '/reports',
    icon: Icons.analytics_outlined,
  ),
  NavDestinationItem(
    label: 'Administration',
    route: '/administration',
    icon: Icons.admin_panel_settings_outlined,
  ),
  NavDestinationItem(
    label: 'Backup & Restore',
    route: '/backup',
    icon: Icons.backup_outlined,
    superAdminOnly: true,
  ),
];

class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign Out',
      message: 'Are you sure you want to end your current session?',
      confirmLabel: 'Sign Out',
    );
    if (confirmed) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider).value;
    final session = authState?.session;
    final isSuperAdmin = session?.roleCode == 'SUPER_ADMIN';

    final visibleItems = armessDestinations
        .where((item) => !item.superAdminOnly || isSuperAdmin)
        .toList();

    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            _DesktopSidebar(
              items: visibleItems,
              currentLocation: currentLocation,
              fullName: session?.fullName ?? 'User',
              roleCode: session?.roleCode ?? '',
              onLogout: () => _confirmLogout(context, ref),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  _TopHeaderBar(
                    currentLocation: currentLocation,
                    items: visibleItems,
                    fullName: session?.fullName ?? 'User',
                    roleCode: session?.roleCode ?? '',
                  ),
                  const Divider(height: 1),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titleForRoute(currentLocation, visibleItems)),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              _UserHeader(
                fullName: session?.fullName ?? 'User',
                roleCode: session?.roleCode ?? '',
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: visibleItems.length,
                  itemBuilder: (context, index) {
                    final item = visibleItems[index];
                    final selected = currentLocation.startsWith(item.route);
                    return ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      selected: selected,
                      selectedColor: AppTheme.primaryNavy,
                      onTap: () {
                        Navigator.of(context).pop();
                        context.go(item.route);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _mobileNavIndex(currentLocation),
        onDestinationSelected: (idx) {
          const mobileRoutes = [
            '/dashboard',
            '/attendance',
            '/members',
            '/bar',
          ];
          context.go(mobileRoutes[idx]);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Members',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_bar_outlined),
            label: 'Bar',
          ),
        ],
      ),
    );
  }

  int _mobileNavIndex(String location) {
    if (location.startsWith('/attendance')) return 1;
    if (location.startsWith('/members')) return 2;
    if (location.startsWith('/bar')) return 3;
    return 0;
  }

  String _titleForRoute(String location, List<NavDestinationItem> items) {
    for (final item in items) {
      if (location.startsWith(item.route)) return item.label;
    }
    return 'MESS';
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.items,
    required this.currentLocation,
    required this.fullName,
    required this.roleCode,
    required this.onLogout,
  });

  final List<NavDestinationItem> items;
  final String currentLocation;
  final String fullName;
  final String roleCode;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SizedBox(
        width: 248,
        child: Column(
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryNavy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.restaurant_menu,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'MESS',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryNavy,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final selected = currentLocation.startsWith(item.route);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    leading: Icon(
                      item.icon,
                      size: 20,
                      color: selected
                          ? AppTheme.primaryNavy
                          : Colors.grey.shade700,
                    ),
                    title: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? AppTheme.primaryNavy
                            : Colors.grey.shade800,
                      ),
                    ),
                    selected: selected,
                    selectedTileColor:
                        AppTheme.primaryNavy.withValues(alpha: 0.08),
                    onTap: () => context.go(item.route),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          _UserHeader(fullName: fullName, roleCode: roleCode),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onLogout,
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Sign Out'),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({
    required this.currentLocation,
    required this.items,
    required this.fullName,
    required this.roleCode,
  });

  final String currentLocation;
  final List<NavDestinationItem> items;
  final String fullName;
  final String roleCode;

  @override
  Widget build(BuildContext context) {
    final current = items.cast<NavDestinationItem?>().firstWhere(
          (i) => currentLocation.startsWith(i!.route),
          orElse: () => null,
        );

    return Container(
      height: 64,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          Text(
            current?.label ?? 'MESS',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryNavy,
                ),
          ),
          const Spacer(),
          Chip(
            avatar: const Icon(
              Icons.offline_pin_outlined,
              size: 16,
              color: AppTheme.successGreen,
            ),
            label: const Text('Offline Mode'),
            backgroundColor: AppTheme.successGreen.withValues(alpha: 0.08),
            side: BorderSide.none,
          ),
          const SizedBox(width: AppSpacing.sm),
          Chip(
            label: Text(
              '$fullName ($roleCode)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppTheme.primaryNavy.withValues(alpha: 0.06),
            side: BorderSide.none,
          ),
        ],
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader({
    required this.fullName,
    required this.roleCode,
  });

  final String fullName;
  final String roleCode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.primaryNavy,
            foregroundColor: Colors.white,
            child: Text(
              fullName.isNotEmpty ? fullName[0].toUpperCase() : 'A',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  roleCode,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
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
