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

  Widget _buildIOSIcon(IconData iconData) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Icon(iconData, size: 22),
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
          top: -2,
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
              height: 58,
              iconSize: 22,
              currentIndex: navigationShell.currentIndex,
              onTap: _onDestinationSelected,
              activeColor:
                  isDark ? AppColors.lightBlue : AppColors.primaryBlue,
              inactiveColor: isDark
                  ? CupertinoColors.systemGrey
                  : AppColors.mutedTextLight,
              backgroundColor: isDark
                  ? const Color(0xFF1C1C1E).withValues(alpha: 0.82)
                  : Colors.white.withValues(alpha: 0.86),
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.06),
                  width: 0.5,
                ),
              ),
              items: [
                BottomNavigationBarItem(
                  icon: _buildIOSIcon(CupertinoIcons.square_grid_2x2),
                  activeIcon:
                      _buildIOSIcon(CupertinoIcons.square_grid_2x2_fill),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: _buildIOSIcon(CupertinoIcons.archivebox),
                  activeIcon: _buildIOSIcon(CupertinoIcons.archivebox_fill),
                  label: 'My Products',
                ),
                BottomNavigationBarItem(
                  icon: _buildBadgedIcon(
                    icon: _buildIOSIcon(CupertinoIcons.cart),
                    count: shoppingCount,
                  ),
                  activeIcon: _buildBadgedIcon(
                    icon: _buildIOSIcon(CupertinoIcons.cart_fill),
                    count: shoppingCount,
                  ),
                  label: 'Belanja',
                ),
                BottomNavigationBarItem(
                  icon: _buildIOSIcon(CupertinoIcons.clock),
                  activeIcon: _buildIOSIcon(CupertinoIcons.clock_fill),
                  label: 'History',
                ),
                BottomNavigationBarItem(
                  icon: _buildIOSIcon(CupertinoIcons.gear),
                  activeIcon: _buildIOSIcon(CupertinoIcons.gear_solid),
                  label: 'Settings',
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            height: 68,
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.dashboard_outlined, size: 22),
                selectedIcon: Icon(Icons.dashboard, size: 22),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined, size: 22),
                selectedIcon: Icon(Icons.inventory_2, size: 22),
                label: 'My Products',
              ),
              NavigationDestination(
                icon: _buildBadgedIcon(
                  icon: const Icon(Icons.shopping_cart_outlined, size: 22),
                  count: shoppingCount,
                ),
                selectedIcon: _buildBadgedIcon(
                  icon: const Icon(Icons.shopping_cart, size: 22),
                  count: shoppingCount,
                ),
                label: 'Belanja',
              ),
              const NavigationDestination(
                icon: Icon(Icons.history_outlined, size: 22),
                selectedIcon: Icon(Icons.history, size: 22),
                label: 'History',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined, size: 22),
                selectedIcon: Icon(Icons.settings, size: 22),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
