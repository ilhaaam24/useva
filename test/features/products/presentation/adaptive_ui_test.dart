import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:useva/core/router/main_navigation_shell.dart';
import 'package:useva/core/utils/platform_adaptive.dart';

void main() {
  testWidgets('PlatformAdaptive detects iOS correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Builder(
          builder: (context) {
            final isApple = PlatformAdaptive.isIOS(context);
            return Text(isApple ? 'Apple Platform' : 'Other Platform');
          },
        ),
      ),
    );

    expect(find.text('Apple Platform'), findsOneWidget);
  });

  testWidgets('PlatformAdaptive detects Android correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Builder(
          builder: (context) {
            final isApple = PlatformAdaptive.isIOS(context);
            return Text(isApple ? 'Apple Platform' : 'Other Platform');
          },
        ),
      ),
    );

    expect(find.text('Other Platform'), findsOneWidget);
  });

  GoRouter createTestRouter() {
    return GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainNavigationShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (context, state) => const Text('Home Content'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/products',
                  builder: (context, state) => const Text('Products Content'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/history',
                  builder: (context, state) => const Text('History Content'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/settings',
                  builder: (context, state) => const Text('Settings Content'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  testWidgets(
      'MainNavigationShell renders glassmorphism CupertinoTabBar on iOS with extendBody',
      (WidgetTester tester) async {
    final router = createTestRouter();

    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(platform: TargetPlatform.iOS),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoTabBar), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.extendBody, isTrue);
  });

  testWidgets('MainNavigationShell renders Material 3 NavigationBar on Android',
      (WidgetTester tester) async {
    final router = createTestRouter();

    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(platform: TargetPlatform.android),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.extendBody, isFalse);
  });
}
