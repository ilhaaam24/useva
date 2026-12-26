import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/core/services/notification_service.dart';
import 'package:useva/features/reminders/domain/services/reminder_service.dart';
import 'package:useva/features/settings/domain/entities/app_settings.dart';
import 'package:useva/features/settings/domain/repositories/settings_repository.dart';
import 'package:useva/features/settings/presentation/bloc/settings_cubit.dart';
import 'package:useva/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:useva/features/settings/presentation/screens/settings_screen.dart';
import 'package:useva/main.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}
class MockNotificationService extends Mock implements NotificationService {}
class MockReminderService extends Mock implements ReminderService {}

void main() {
  late MockSettingsRepository mockSettingsRepository;
  late MockNotificationService mockNotificationService;
  late MockReminderService mockReminderService;
  late ThemeCubit themeCubit;

  setUpAll(() {
    registerFallbackValue(const AppSettings());
  });

  setUp(() {
    mockSettingsRepository = MockSettingsRepository();
    mockNotificationService = MockNotificationService();
    mockReminderService = MockReminderService();
    themeCubit = ThemeCubit();

    if (sl.isRegistered<SettingsCubit>()) {
      sl.unregister<SettingsCubit>();
    }
    sl.registerFactory(
      () => SettingsCubit(
        settingsRepository: mockSettingsRepository,
        notificationService: mockNotificationService,
        reminderService: mockReminderService,
        themeCubit: themeCubit,
      ),
    );
  });

  tearDown(() async {
    await themeCubit.close();
    if (sl.isRegistered<SettingsCubit>()) {
      sl.unregister<SettingsCubit>();
    }
  });

  testWidgets('toggling notifications OFF cancels reminders and saves settings',
      (tester) async {
    when(() => mockSettingsRepository.getSettings())
        .thenAnswer((_) async => const AppSettings(notificationsEnabled: true));
    when(() => mockSettingsRepository.saveSettings(any()))
        .thenAnswer((_) async {});
    when(() => mockReminderService.cancelAllReminders())
        .thenAnswer((_) async {});

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Enable Local Reminders'), findsOneWidget);
    expect(find.text('D-7, D-3, D-1, D-0'), findsOneWidget);

    await tester.tap(find.byKey(const Key('notifications_toggle_switch')));
    await tester.pumpAndSettle();

    verify(() => mockReminderService.cancelAllReminders()).called(1);
    verify(
      () => mockSettingsRepository.saveSettings(
        const AppSettings(notificationsEnabled: false),
      ),
    ).called(1);
  });

  testWidgets(
      'toggling notifications ON when permission denied displays warning banner (Task 7.9)',
      (tester) async {
    when(() => mockSettingsRepository.getSettings())
        .thenAnswer((_) async => const AppSettings(notificationsEnabled: false));
    when(() => mockNotificationService.requestPermissions())
        .thenAnswer((_) async => false);
    when(() => mockSettingsRepository.saveSettings(any()))
        .thenAnswer((_) async {});

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('notifications_toggle_switch')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_denied_banner')), findsOneWidget);
    expect(find.text('Notification Permission Disabled'), findsOneWidget);
    verifyNever(() => mockReminderService.rescheduleAllActiveProducts());
  });

  testWidgets(
      'custom reminder offsets, EXP/PAO toggles, and About section work cleanly (Tasks 14.1-14.3)',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    when(() => mockSettingsRepository.getSettings())
        .thenAnswer((_) async => const AppSettings(notificationsEnabled: true));
    when(() => mockSettingsRepository.saveSettings(any()))
        .thenAnswer((_) async {});
    when(() => mockReminderService.rescheduleAllActiveProducts())
        .thenAnswer((_) async => const ReminderScheduleResult());

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    // Verify About section & version info (Task 14.3)
    expect(find.text('Useva'), findsOneWidget);
    expect(find.byKey(const Key('app_version_text')), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);

    // Toggle H-14 custom offset ON (Task 14.1)
    await tester.tap(find.byKey(const Key('offset_chip_14')));
    await tester.pumpAndSettle();
    expect(find.text('D-14, D-7, D-3, D-1, D-0'), findsOneWidget);
    verify(
      () => mockSettingsRepository.saveSettings(
        const AppSettings(
          notificationsEnabled: true,
          reminderOffsets: [14, 7, 3, 1, 0],
        ),
      ),
    ).called(1);

    // Toggle EXP reminders OFF (Task 14.2)
    await tester.tap(find.byKey(const Key('exp_reminders_switch')));
    await tester.pumpAndSettle();
    verify(
      () => mockSettingsRepository.saveSettings(
        const AppSettings(
          notificationsEnabled: true,
          reminderOffsets: [14, 7, 3, 1, 0],
          expRemindersEnabled: false,
        ),
      ),
    ).called(1);

    // Toggle PAO reminders OFF (Task 14.2)
    await tester.tap(find.byKey(const Key('pao_reminders_switch')));
    await tester.pumpAndSettle();
    verify(
      () => mockSettingsRepository.saveSettings(
        const AppSettings(
          notificationsEnabled: true,
          reminderOffsets: [14, 7, 3, 1, 0],
          expRemindersEnabled: false,
          paoRemindersEnabled: false,
        ),
      ),
    ).called(1);

    verify(() => mockReminderService.rescheduleAllActiveProducts()).called(3);

    // Switch theme mode to Dark -> saves setting and updates ThemeCubit
    await tester.tap(find.byKey(const Key('theme_mode_dark')));
    await tester.pumpAndSettle();
    expect(themeCubit.state, equals(ThemeMode.dark));
    verify(
      () => mockSettingsRepository.saveSettings(
        const AppSettings(
          notificationsEnabled: true,
          reminderOffsets: [14, 7, 3, 1, 0],
          expRemindersEnabled: false,
          paoRemindersEnabled: false,
          themeMode: AppThemeMode.dark,
        ),
      ),
    ).called(1);

    // Verify Data & Categories entries exist
    expect(find.byKey(const Key('manage_categories_tile')), findsOneWidget);
    expect(find.byKey(const Key('export_backup_button')), findsOneWidget);
    expect(find.byKey(const Key('import_backup_button')), findsOneWidget);
  });

  testWidgets('tapping Kirim Notifikasi Tes fires instant notification',
      (tester) async {
    when(() => mockSettingsRepository.getSettings())
        .thenAnswer((_) async => const AppSettings(notificationsEnabled: true));
    when(() => mockNotificationService.requestPermissions())
        .thenAnswer((_) async => true);
    when(
      () => mockNotificationService.showInstantNotification(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('test_notification_tile')));
    await tester.pumpAndSettle();

    verify(
      () => mockNotificationService.showInstantNotification(
        id: 999999,
        title: 'Useva Reminders Active',
        body: 'Notifications are working properly on your device.',
      ),
    ).called(1);
    expect(find.text('Test notification sent.'), findsOneWidget);
  });

  testWidgets(
      'End-to-end theme switching updates UsevaApp MaterialApp themeMode and brightness',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await di.sl.reset();
    final testDb = AppDatabase(NativeDatabase.memory());
    di.sl.registerLazySingleton<AppDatabase>(() => testDb);
    await di.init();
    addTearDown(() async {
      await testDb.close();
      await di.sl.reset();
    });

    await tester.pumpWidget(const UsevaApp());
    await tester.pumpAndSettle();

    // Navigate to Settings tab
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    // Switch to Dark mode
    await tester.tap(find.byKey(const Key('theme_mode_dark')));
    await tester.pumpAndSettle();

    final darkApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(darkApp.themeMode, equals(ThemeMode.dark));
    final settingsCtxDark = tester.element(find.byType(SettingsScreen));
    expect(Theme.of(settingsCtxDark).brightness, equals(Brightness.dark));

    // Switch to Light mode
    await tester.tap(find.byKey(const Key('theme_mode_light')));
    await tester.pumpAndSettle();

    final lightApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(lightApp.themeMode, equals(ThemeMode.light));
    final settingsCtxLight = tester.element(find.byType(SettingsScreen));
    expect(Theme.of(settingsCtxLight).brightness, equals(Brightness.light));

    // Switch back to System mode
    await tester.tap(find.byKey(const Key('theme_mode_system')));
    await tester.pumpAndSettle();

    final systemApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(systemApp.themeMode, equals(ThemeMode.system));

    // Cleanly unmount Drift streams
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });
}

