import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/calendar/presentation/screens/calendar_screen.dart';
import '../../features/categories/presentation/screens/manage_categories_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/products/domain/entities/product.dart';
import '../../features/products/presentation/screens/add_product_screen.dart';
import '../../features/products/presentation/screens/edit_product_screen.dart';
import '../../features/products/presentation/screens/product_detail_screen.dart';
import '../../features/products/presentation/screens/products_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/shopping_list/domain/entities/shopping_list_item.dart';
import '../../features/shopping_list/presentation/screens/shopping_list_screen.dart';
import '../../features/templates/domain/entities/product_template.dart';
import 'main_navigation_shell.dart';

class AppRouter {
  static const String onboarding = '/onboarding';
  static const String home = '/';
  static const String products = '/products';
  static const String shoppingList = '/shopping-list';
  static const String calendar = '/calendar';
  static const String history = '/history';
  static const String settings = '/settings';
  static const String manageCategories = '/settings/categories';
  static const String addProduct = '/products/add';
  static const String productDetail = '/products/:id';
  static const String editProduct = '/products/:id/edit';

  static String productDetailPath(String id) => '/products/$id';
  static String editProductPath(String id) => '/products/$id/edit';

  static GoRouter? _activeRouter;

  static GoRouter get router {
    _activeRouter ??= createRouter();
    return _activeRouter!;
  }

  /// Creates a GoRouter instance with optional first-launch onboarding route.
  static GoRouter createRouter({bool showOnboarding = false}) {
    final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
    final instance = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: showOnboarding ? onboarding : home,
      routes: [
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: onboarding,
          builder: (context, state) => const OnboardingScreen(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainNavigationShell(navigationShell: navigationShell);
          },
          branches: [
            // Branch 0: Home / Dashboard
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: home,
                  builder: (context, state) => const DashboardScreen(),
                ),
              ],
            ),
            // Branch 1: My Products
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: products,
                  builder: (context, state) => const ProductsScreen(),
                ),
              ],
            ),
            // Branch 2: Shopping List (Sprint 12)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: shoppingList,
                  builder: (context, state) => const ShoppingListScreen(),
                ),
              ],
            ),
            // Branch 3: History
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: history,
                  builder: (context, state) => const HistoryScreen(),
                ),
              ],
            ),
            // Branch 4: Settings
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: settings,
                  builder: (context, state) => const SettingsScreen(),
                ),
              ],
            ),
          ],
        ),
        // Full-screen / root routes
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: manageCategories,
          builder: (context, state) => const ManageCategoriesScreen(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: calendar,
          builder: (context, state) {
            final initialDate =
                state.extra is DateTime ? state.extra as DateTime : null;
            return CalendarScreen(initialDate: initialDate);
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: addProduct,
          builder: (context, state) {
            final template = state.extra is ProductTemplate
                ? state.extra as ProductTemplate
                : null;
            final shoppingItem = state.extra is ShoppingListItem
                ? state.extra as ShoppingListItem
                : null;
            final duplicateProduct = state.extra is Product
                ? state.extra as Product
                : null;
            return AddProductScreen(
              initialTemplate: template,
              initialShoppingItem: shoppingItem,
              initialDuplicateProduct: duplicateProduct,
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: productDetail,
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            return ProductDetailScreen(productId: id);
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: editProduct,
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            return EditProductScreen(productId: id);
          },
        ),
      ],
    );
    _activeRouter = instance;
    return instance;
  }

  /// Opens Product Detail when a user taps a scheduled reminder notification (Task 7.11).
  static void handleNotificationPayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) return;
    router.push(productDetailPath(payload.trim()));
  }
}
