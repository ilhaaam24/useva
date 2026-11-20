import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/shopping_list/domain/usecases/get_shopping_list.dart';
import '../di/injection_container.dart';
import '../theme/app_colors.dart';
import '../utils/platform_adaptive.dart';

class MainNavigationShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainNavigationShell({super.key, required this.navigationShell});

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  Widget _buildBadgedIcon({
    required Widget icon,
    required int count,
  }) {
    if (count <= 0) return icon;
    final label = count > 99 ? '99+' : '$count';
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          top: -5,
          right: -9,
          child: Container(
            key: const Key('nav_shopping_badge'),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final countStream = sl.isRegistered<GetShoppingList>()
        ? sl<GetShoppingList>().watchItemCount()
        : Stream.value(0);

    return StreamBuilder<int>(
      stream: countStream,
      initialData: 0,
      builder: (context, snapshot) {
        final shoppingCount = snapshot.data ?? 0;

        if (isIOS) {
          return Scaffold(
            extendBody: true,
            body: navigationShell,
            bottomNavigationBar: CupertinoTabBar(
              currentIndex: navigationShell.currentIndex,
              onTap: _onDestinationSelected,
              activeColor: AppColors.primaryBlue,
              inactiveColor: isDark
                  ? CupertinoColors.systemGrey
                  : AppColors.mutedTextLight,
              backgroundColor: isDark
                  ? const Color(0xFF1F242E).withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.75),
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  width: 1,
                ),
              ),
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.square_grid_2x2),
                  activeIcon: Icon(CupertinoIcons.square_grid_2x2_fill),
                  label: 'Home',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.archivebox),
                  activeIcon: Icon(CupertinoIcons.archivebox_fill),
                  label: 'My Products',
                ),
                BottomNavigationBarItem(
                  icon: _buildBadgedIcon(
                    icon: const Icon(CupertinoIcons.cart),
                    count: shoppingCount,
                  ),
                  activeIcon: _buildBadgedIcon(
                    icon: const Icon(CupertinoIcons.cart_fill),
                    count: shoppingCount,
                  ),
                  label: 'Belanja',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.clock),
                  activeIcon: Icon(CupertinoIcons.clock_fill),
                  label: 'History',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.gear),
                  activeIcon: Icon(CupertinoIcons.gear_solid),
                  label: 'Settings',
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'My Products',
              ),
              NavigationDestination(
                icon: _buildBadgedIcon(
                  icon: const Icon(Icons.shopping_cart_outlined),
                  count: shoppingCount,
                ),
                selectedIcon: _buildBadgedIcon(
                  icon: const Icon(Icons.shopping_cart),
                  count: shoppingCount,
                ),
                label: 'Belanja',
              ),
              const NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history),
                label: 'History',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
