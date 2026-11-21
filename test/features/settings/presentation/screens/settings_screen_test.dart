import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/core/services/notification_service.dart';
import 'package:useva/features/reminders/domain/services/reminder_service.dart';
import 'package:useva/features/settings/domain/entities/app_settings.dart';
import 'package:useva/features/settings/domain/repositories/settings_repository.dart';
import 'package:useva/features/settings/presentation/bloc/settings_cubit.dart';
import 'package:useva/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:useva/features/settings/presentation/screens/settings_screen.dart';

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

    expect(find.text('Aktifkan Pengingat Lokal'), findsOneWidget);
    expect(find.text('H-7, H-3, H-1, H-0'), findsOneWidget);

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
    expect(find.text('Izin Notifikasi Tidak Aktif'), findsOneWidget);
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
    expect(find.text('H-14, H-7, H-3, H-1, H-0'), findsOneWidget);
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
}

