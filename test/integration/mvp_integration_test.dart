import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/core/services/notification_service.dart';
import 'package:useva/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:useva/features/history/domain/usecases/get_history_products.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_consumed.dart';
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/add_product_state.dart';
import 'package:useva/features/products/presentation/bloc/edit_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/edit_product_state.dart';
import 'package:useva/features/products/presentation/bloc/product_detail_cubit.dart';
import 'package:useva/features/reminders/domain/repositories/reminder_repository.dart';

class ScheduledRecord {
  final int id;
  final String title;
  final String body;
  final DateTime scheduledDate;
  final String? payload;

  const ScheduledRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    this.payload,
  });
}

class FakeNotificationService implements NotificationService {
  final Map<int, ScheduledRecord> scheduled = {};
  final List<int> cancelledIds = [];

  @override
  bool get isInitialized => true;

  @override
  bool get hasPermission => true;

  @override
  Future<bool> initialize({void Function(String? payload)? onNotificationTap}) async =>
      true;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    scheduled[id] = ScheduledRecord(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      payload: payload,
    );
  }

  @override
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {}

  @override
  Future<void> cancelNotification(int id) async {
    scheduled.remove(id);
    cancelledIds.add(id);
  }

  @override
  Future<void> cancelAllForProduct(List<int> notificationIds) async {
    for (final id in notificationIds) {
      await cancelNotification(id);
    }
  }

  @override
  Future<void> cancelAll() async {
    cancelledIds.addAll(scheduled.keys);
    scheduled.clear();
  }
}

void main() {
  late AppDatabase testDb;
  late FakeNotificationService fakeNotifications;

  setUp(() async {
    await di.sl.reset();
    testDb = AppDatabase(NativeDatabase.memory());
    fakeNotifications = FakeNotificationService();
    di.sl.registerLazySingleton<AppDatabase>(() => testDb);
    di.sl.registerLazySingleton<NotificationService>(() => fakeNotifications);
    await di.init();
  });

  tearDown(() async {
    await testDb.close();
    await di.sl.reset();
  });

  Future<Product> addProductViaCubit({
    required String name,
    required DateTime expiryDate,
    String categoryId = 'cat_food_beverage',
  }) async {
    final cubit = di.sl<AddProductCubit>();
    await cubit.submitProduct(
      name: name,
      categoryId: categoryId,
      expiryDate: expiryDate,
    );
    final state = cubit.state;
    await cubit.close();
    expect(state, isA<AddProductSuccess>());
    return (state as AddProductSuccess).product;
  }

  testWidgets(
      'Task 9.12: adding product displays it on Dashboard with priority & schedules reminders',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiryIn3Days = today.add(const Duration(days: 3));

    final added = await addProductViaCubit(
      name: 'Susu Almond Fresh',
      expiryDate: expiryIn3Days,
    );

    // Reminders scheduled for H-3/H-1/H-0 (at least H-1 and H-0 in the future)
    final savedReminders =
        await di.sl<ReminderRepository>().getRemindersForProduct(added.id);
    expect(savedReminders, isNotEmpty);
    expect(fakeNotifications.scheduled, isNotEmpty);

    // Open Dashboard and verify product appears in Upcoming section
    await tester.pumpWidget(
      MaterialApp(home: DashboardScreen(now: today)),
    );
    await tester.pumpAndSettle();

    final upcomingSection = find.byKey(const Key('dashboard_upcoming_section'));
    expect(upcomingSection, findsOneWidget);
    expect(
      find.descendant(
        of: upcomingSection,
        matching: find.text('Susu Almond Fresh'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('EXP in 3 days'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });

  test('Task 9.13: editing product EXP reschedules reminders and cancels old ones',
      () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initialExpiry = today.add(const Duration(days: 15));
    final updatedExpiry = today.add(const Duration(days: 4));

    final added = await addProductViaCubit(
      name: 'Yogurt Greek',
      expiryDate: initialExpiry,
    );

    final reminderRepo = di.sl<ReminderRepository>();
    final initialReminders = await reminderRepo.getRemindersForProduct(added.id);
    expect(initialReminders.length, equals(4)); // H-7, H-3, H-1, H-0
    final initialNotificationIds =
        initialReminders.map((r) => r.notificationId).toSet();
    final initialH0Id =
        initialReminders.firstWhere((r) => r.daysBefore == 0).notificationId;
    final initialH0Date = fakeNotifications.scheduled[initialH0Id]!.scheduledDate;

    // Edit EXP date via EditProductCubit
    final editCubit = di.sl<EditProductCubit>();
    await editCubit.loadProduct(added.id);
    await editCubit.submitUpdate(
      originalProduct: added,
      name: added.name,
      categoryId: added.categoryId,
      expiryDate: updatedExpiry,
    );
    expect(editCubit.state, isA<EditProductSuccess>());
    await editCubit.close();

    // Old notification IDs must have been cancelled
    for (final oldId in initialNotificationIds) {
      expect(fakeNotifications.cancelledIds, contains(oldId));
    }

    // Updated reminders in DB must match new expiry date (H-3, H-1, H-0 -> 3 reminders)
    final updatedReminders = await reminderRepo.getRemindersForProduct(added.id);
    expect(updatedReminders.length, equals(3));
    final updatedH0Id =
        updatedReminders.firstWhere((r) => r.daysBefore == 0).notificationId;
    final updatedH0Date = fakeNotifications.scheduled[updatedH0Id]!.scheduledDate;
    expect(updatedH0Date, isNot(equals(initialH0Date)));
    expect(updatedH0Date.year, equals(updatedExpiry.year));
    expect(updatedH0Date.month, equals(updatedExpiry.month));
    expect(updatedH0Date.day, equals(updatedExpiry.day));
  });

  test('Task 9.14: deleting product cancels all scheduled reminders and removes DB rows',
      () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = today.add(const Duration(days: 12));

    final added = await addProductViaCubit(
      name: 'Keju Cheddar',
      expiryDate: expiry,
    );

    final reminderRepo = di.sl<ReminderRepository>();
    final initialReminders = await reminderRepo.getRemindersForProduct(added.id);
    expect(initialReminders, isNotEmpty);
    final scheduledIds = initialReminders.map((r) => r.notificationId).toList();

    // Delete via ProductDetailCubit
    final detailCubit = di.sl<ProductDetailCubit>();
    await detailCubit.deleteCurrentProduct(added.id);
    await detailCubit.close();

    // Verify all notification IDs were cancelled and DB reminders deleted
    for (final id in scheduledIds) {
      expect(fakeNotifications.cancelledIds, contains(id));
      expect(fakeNotifications.scheduled.containsKey(id), isFalse);
    }
    final remainingReminders =
        await reminderRepo.getRemindersForProduct(added.id);
    expect(remainingReminders, isEmpty);

    // Product no longer in active products
    final activeProducts = await di.sl<GetActiveProducts>()();
    expect(activeProducts.any((p) => p.id == added.id), isFalse);
  });

  testWidgets(
      'Task 9.15: marking product consumed removes it from active list & Dashboard, cancels reminders, and moves to History',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = today.add(const Duration(days: 5));

    final added = await addProductViaCubit(
      name: 'Serum Vitamin C',
      categoryId: 'cat_skincare_beauty',
      expiryDate: expiry,
    );

    final reminderRepo = di.sl<ReminderRepository>();
    final initialReminders = await reminderRepo.getRemindersForProduct(added.id);
    expect(initialReminders, isNotEmpty);
    final scheduledIds = initialReminders.map((r) => r.notificationId).toList();

    // Mark as consumed
    await di.sl<MarkProductAsConsumed>()(added);

    // 1. Reminders cancelled and removed from DB
    for (final id in scheduledIds) {
      expect(fakeNotifications.cancelledIds, contains(id));
      expect(fakeNotifications.scheduled.containsKey(id), isFalse);
    }
    expect(await reminderRepo.getRemindersForProduct(added.id), isEmpty);

    // 2. Removed from active products
    final activeProducts = await di.sl<GetActiveProducts>()();
    expect(activeProducts.any((p) => p.id == added.id), isFalse);

    // 3. Present in History as Consumed
    final historyProducts = await di.sl<GetHistoryProducts>()();
    expect(historyProducts.length, equals(1));
    expect(historyProducts.first.id, equals(added.id));
    expect(historyProducts.first.lifecycleStatus, equals(LifecycleStatus.consumed));

    // 4. Dashboard no longer shows the consumed product
    await tester.pumpWidget(
      MaterialApp(home: DashboardScreen(now: today)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dashboard_empty_state')), findsOneWidget);
    expect(find.text('Serum Vitamin C'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });
}
