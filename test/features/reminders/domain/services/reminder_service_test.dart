import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/services/notification_service.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/repositories/product_repository.dart';
import 'package:useva/features/reminders/domain/entities/reminder_setting.dart';
import 'package:useva/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:useva/features/reminders/domain/services/reminder_service.dart';
import 'package:useva/features/settings/domain/entities/app_settings.dart';
import 'package:useva/features/settings/domain/repositories/settings_repository.dart';

class MockNotificationService extends Mock implements NotificationService {}
class MockReminderRepository extends Mock implements ReminderRepository {}
class MockSettingsRepository extends Mock implements SettingsRepository {}
class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockNotificationService mockNotificationService;
  late MockReminderRepository mockReminderRepository;
  late MockSettingsRepository mockSettingsRepository;
  late MockProductRepository mockProductRepository;
  late ReminderService reminderService;

  final referenceNow = DateTime(2026, 11, 20, 8, 0);

  setUp(() {
    mockNotificationService = MockNotificationService();
    mockReminderRepository = MockReminderRepository();
    mockSettingsRepository = MockSettingsRepository();
    mockProductRepository = MockProductRepository();

    reminderService = ReminderService(
      notificationService: mockNotificationService,
      reminderRepository: mockReminderRepository,
      settingsRepository: mockSettingsRepository,
      productRepository: mockProductRepository,
    );

    when(() => mockSettingsRepository.getSettings())
        .thenAnswer((_) async => const AppSettings());
    when(() => mockNotificationService.hasPermission).thenReturn(true);
    when(
      () => mockNotificationService.scheduleNotification(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockReminderRepository.saveRemindersForProduct(any(), any()))
        .thenAnswer((_) async {});
  });

  // =========================================================================
  // Task 7.13: Schedule, Reschedule, Cancel logic + EXP/PAO offsets
  // =========================================================================
  group('scheduleRemindersForProduct', () {
    test('schedules H-7, H-3, H-1, H-0 separately for EXP and PAO and persists records', () async {
      final product = Product(
        id: 'prod_1',
        name: 'Serum Niacinamide',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 12, 15), // 4 future offsets
        openedDate: DateTime(2026, 6, 25),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 25 Dec 2026 -> 4 future offsets
        lifecycleStatus: LifecycleStatus.inUse,
        createdAt: DateTime(2026, 6, 1),
        updatedAt: DateTime(2026, 6, 1),
      );

      final result = await reminderService.scheduleRemindersForProduct(
        product,
        now: referenceNow,
      );

      expect(result.scheduledCount, 8);
      expect(result.permissionDenied, isFalse);
      expect(result.notificationsDisabled, isFalse);

      // Verify 8 notifications scheduled with payload = product.id
      verify(
        () => mockNotificationService.scheduleNotification(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          payload: 'prod_1',
        ),
      ).called(8);

      // Verify 8 ReminderSetting records saved (4 EXP + 4 PAO)
      final captured = verify(
        () => mockReminderRepository.saveRemindersForProduct(
          'prod_1',
          captureAny(),
        ),
      ).captured.single as List<ReminderSetting>;

      expect(captured.length, 8);
      expect(
        captured.where((r) => r.dateType == ReminderDateType.expiry).length,
        4,
      );
      expect(
        captured.where((r) => r.dateType == ReminderDateType.pao).length,
        4,
      );
    });

    test('skips offsets whose trigger date is already in the past', () async {
      // EXP is 22 Nov 2026 (2 days after 20 Nov 08:00):
      // H-7 (15 Nov), H-3 (19 Nov) are past -> skipped
      // H-1 (21 Nov 09:00), H-0 (22 Nov 09:00) are future -> scheduled!
      final product = Product(
        id: 'prod_short',
        name: 'Susu Segar',
        categoryId: 'cat_food_beverage',
        expiryDate: DateTime(2026, 11, 22),
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );

      final result = await reminderService.scheduleRemindersForProduct(
        product,
        now: referenceNow,
      );

      expect(result.scheduledCount, 2);
      final captured = verify(
        () => mockReminderRepository.saveRemindersForProduct(
          'prod_short',
          captureAny(),
        ),
      ).captured.single as List<ReminderSetting>;
      expect(captured.map((r) => r.daysBefore).toList(), equals([1, 0]));
    });

    test('returns notificationsDisabled when notifications are turned off in settings', () async {
      when(() => mockSettingsRepository.getSettings()).thenAnswer(
        (_) async => const AppSettings(notificationsEnabled: false),
      );

      final product = Product(
        id: 'prod_off',
        name: 'Roti',
        categoryId: 'cat_food_beverage',
        expiryDate: DateTime(2026, 12, 10),
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );

      final result = await reminderService.scheduleRemindersForProduct(
        product,
        now: referenceNow,
      );

      expect(result.notificationsDisabled, isTrue);
      expect(result.scheduledCount, 0);
      verifyNever(
        () => mockNotificationService.scheduleNotification(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          payload: any(named: 'payload'),
        ),
      );
    });

    test('returns permissionDenied when permission is denied', () async {
      when(() => mockNotificationService.hasPermission).thenReturn(false);
      when(() => mockNotificationService.requestPermissions())
          .thenAnswer((_) async => false);

      final product = Product(
        id: 'prod_denied',
        name: 'Sunscreen',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 12, 10),
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );

      final result = await reminderService.scheduleRemindersForProduct(
        product,
        now: referenceNow,
      );

      expect(result.permissionDenied, isTrue);
      expect(result.scheduledCount, 0);
      verifyNever(
        () => mockReminderRepository.saveRemindersForProduct(any(), any()),
      );
    });

    test('does not schedule reminders for consumed or discarded products', () async {
      final consumed = Product(
        id: 'prod_done',
        name: 'Toner',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 12, 10),
        lifecycleStatus: LifecycleStatus.consumed,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );

      final result = await reminderService.scheduleRemindersForProduct(
        consumed,
        now: referenceNow,
      );

      expect(result.scheduledCount, 0);
      verifyNever(
        () => mockNotificationService.scheduleNotification(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          payload: any(named: 'payload'),
        ),
      );
    });
  });

  group('rescheduleRemindersForProduct & cancelRemindersForProduct', () {
    test('cancelRemindersForProduct cancels existing notification IDs and deletes DB records', () async {
      final existing = [
        const ReminderSetting(
          id: 'r1',
          productId: 'prod_1',
          dateType: ReminderDateType.expiry,
          daysBefore: 7,
          notificationId: 101,
        ),
        const ReminderSetting(
          id: 'r2',
          productId: 'prod_1',
          dateType: ReminderDateType.expiry,
          daysBefore: 0,
          notificationId: 102,
        ),
      ];

      when(() => mockReminderRepository.getRemindersForProduct('prod_1'))
          .thenAnswer((_) async => existing);
      when(() => mockNotificationService.cancelAllForProduct([101, 102]))
          .thenAnswer((_) async {});
      when(() => mockReminderRepository.deleteRemindersForProduct('prod_1'))
          .thenAnswer((_) async {});

      await reminderService.cancelRemindersForProduct('prod_1');

      verify(() => mockNotificationService.cancelAllForProduct([101, 102]))
          .called(1);
      verify(() => mockReminderRepository.deleteRemindersForProduct('prod_1'))
          .called(1);
    });

    test('rescheduleRemindersForProduct cancels old reminders then schedules new ones', () async {
      final oldReminder = const ReminderSetting(
        id: 'r_old',
        productId: 'prod_2',
        dateType: ReminderDateType.expiry,
        daysBefore: 7,
        notificationId: 555,
      );

      when(() => mockReminderRepository.getRemindersForProduct('prod_2'))
          .thenAnswer((_) async => [oldReminder]);
      when(() => mockNotificationService.cancelAllForProduct([555]))
          .thenAnswer((_) async {});
      when(() => mockReminderRepository.deleteRemindersForProduct('prod_2'))
          .thenAnswer((_) async {});

      final updatedProduct = Product(
        id: 'prod_2',
        name: 'Moisturizer',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 12, 30),
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 20),
      );

      final result = await reminderService.rescheduleRemindersForProduct(
        updatedProduct,
        now: referenceNow,
      );

      expect(result.scheduledCount, 4);
      verify(() => mockNotificationService.cancelAllForProduct([555]))
          .called(1);
      verify(() => mockReminderRepository.deleteRemindersForProduct('prod_2'))
          .called(1);
      verify(
        () => mockReminderRepository.saveRemindersForProduct('prod_2', any()),
      ).called(1);
    });
  });

  group('buildNotificationContent (Task 7.10)', () {
    test('includes product name, date type EXP/PAO, and remaining days', () {
      final exp3 = ReminderService.buildNotificationContent(
        productName: 'Susu UHT',
        dateType: ReminderDateType.expiry,
        daysBefore: 3,
      );
      expect(exp3.title, 'Pengingat EXP: Susu UHT');
      expect(exp3.body, contains('Susu UHT'));
      expect(exp3.body, contains('EXP'));
      expect(exp3.body, contains('3 hari'));

      final pao0 = ReminderService.buildNotificationContent(
        productName: 'Serum C',
        dateType: ReminderDateType.pao,
        daysBefore: 0,
      );
      expect(pao0.title, 'Pengingat PAO: Serum C');
      expect(pao0.body, contains('Serum C'));
      expect(pao0.body, contains('PAO'));
      expect(pao0.body, contains('hari ini'));
    });
  });
}

