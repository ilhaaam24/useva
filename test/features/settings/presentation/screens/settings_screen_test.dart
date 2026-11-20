import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/core/services/notification_service.dart';
import 'package:useva/features/reminders/domain/services/reminder_service.dart';
import 'package:useva/features/settings/domain/entities/app_settings.dart';
import 'package:useva/features/settings/domain/repositories/settings_repository.dart';
import 'package:useva/features/settings/presentation/bloc/settings_cubit.dart';
import 'package:useva/features/settings/presentation/screens/settings_screen.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}
class MockNotificationService extends Mock implements NotificationService {}
class MockReminderService extends Mock implements ReminderService {}

void main() {
  late MockSettingsRepository mockSettingsRepository;
  late MockNotificationService mockNotificationService;
  late MockReminderService mockReminderService;

  setUpAll(() {
    registerFallbackValue(const AppSettings());
  });

  setUp(() {
    mockSettingsRepository = MockSettingsRepository();
    mockNotificationService = MockNotificationService();
    mockReminderService = MockReminderService();

    if (sl.isRegistered<SettingsCubit>()) {
      sl.unregister<SettingsCubit>();
    }
    sl.registerFactory(
      () => SettingsCubit(
        settingsRepository: mockSettingsRepository,
        notificationService: mockNotificationService,
        reminderService: mockReminderService,
      ),
    );
  });

  tearDown(() {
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
}

