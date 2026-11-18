import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/main.dart';

void main() {
  setUp(() async {
    await di.init();
  });

  testWidgets('App renders navigation bar and dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const UsevaApp());
    await tester.pumpAndSettle();

    // Verify Bottom Navigation items exist
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Products'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Verify initial screen is Dashboard (Home) with Useva app bar title
    expect(find.text('Useva'), findsOneWidget);
    expect(find.text('Dashboard (Home)'), findsOneWidget);
  });
}
