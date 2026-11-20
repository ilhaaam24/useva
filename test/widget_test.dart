import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/main.dart';

void main() {
  late AppDatabase testDb;

  setUp(() async {
    await di.sl.reset();
    testDb = AppDatabase(NativeDatabase.memory());
    di.sl.registerLazySingleton<AppDatabase>(() => testDb);
    await di.init();
  });

  tearDown(() async {
    await testDb.close();
    await di.sl.reset();
  });

  testWidgets('App renders navigation bar and dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const UsevaApp());
    await tester.pumpAndSettle();

    // Verify Bottom Navigation items exist
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Products'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Verify initial screen is Dashboard (Home) with Useva app bar title
    expect(find.text('Useva'), findsOneWidget);
    expect(find.byKey(const Key('dashboard_empty_state')), findsOneWidget);

    // Cleanly unmount widgets and flush Drift's stream cleanup timer
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });
}
