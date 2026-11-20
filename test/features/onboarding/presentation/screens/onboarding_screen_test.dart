import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:useva/features/settings/domain/repositories/settings_repository.dart';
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

  testWidgets(
      'navigates through 3 onboarding slides and persists hasSeenOnboarding = true',
      (tester) async {
    var completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          onCompleted: () => completed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Slide 1
    expect(find.text('01 · USEVA'), findsOneWidget);
    expect(find.text('Ketahui Apa yang Anda Miliki'), findsOneWidget);
    expect(find.byKey(const Key('onboarding_skip_button')), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);

    // Tap Lanjut -> Slide 2
    await tester.tap(find.byKey(const Key('onboarding_primary_button')));
    await tester.pumpAndSettle();

    expect(find.text('02 · EXP & PAO'), findsOneWidget);
    expect(find.text('Pantau EXP dan PAO Tanpa Tertukar'), findsOneWidget);
    expect(find.byKey(const Key('onboarding_skip_button')), findsOneWidget);

    // Tap Lanjut -> Slide 3
    await tester.tap(find.byKey(const Key('onboarding_primary_button')));
    await tester.pumpAndSettle();

    expect(find.text('03 · USE FIRST'), findsOneWidget);
    expect(
      find.text('Dashboard Prioritas & Pengingat Tepat Waktu'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('onboarding_skip_button')), findsNothing);
    expect(find.text('Mulai Gunakan Useva'), findsOneWidget);

    // Complete onboarding
    await tester.tap(find.byKey(const Key('onboarding_primary_button')));
    await tester.pumpAndSettle();

    expect(completed, isTrue);

    // Verify flag persisted in Drift SQLite AppSettings
    final settings = await di.sl<SettingsRepository>().getSettings();
    expect(settings.hasSeenOnboarding, isTrue);
  });

  testWidgets('skip button immediately persists hasSeenOnboarding = true',
      (tester) async {
    var completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          onCompleted: () => completed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onboarding_skip_button')));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    final settings = await di.sl<SettingsRepository>().getSettings();
    expect(settings.hasSeenOnboarding, isTrue);
  });

  testWidgets(
      'UsevaApp shows onboarding when showOnboarding is true and navigates to Home after skip',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const UsevaApp(showOnboarding: true));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding_screen')), findsOneWidget);
    expect(find.text('Ketahui Apa yang Anda Miliki'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding_skip_button')));
    await tester.pumpAndSettle();

    // Should now be on Dashboard Home
    expect(find.byKey(const Key('onboarding_screen')), findsNothing);
    expect(find.byKey(const Key('dashboard_empty_state')), findsOneWidget);

    final settings = await di.sl<SettingsRepository>().getSettings();
    expect(settings.hasSeenOnboarding, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });
}

