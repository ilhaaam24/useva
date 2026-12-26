import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/core/services/notification_service.dart';
import 'package:useva/features/history/domain/usecases/get_history_products.dart';
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_consumed.dart';
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/add_product_state.dart';
import 'package:useva/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:useva/features/reminders/domain/services/reminder_service.dart';
import 'package:useva/features/settings/domain/repositories/settings_repository.dart';
import 'package:useva/features/shopping_list/domain/usecases/add_to_shopping_list.dart';
import 'package:useva/features/shopping_list/domain/usecases/create_product_from_shopping_item.dart';
import 'package:useva/features/shopping_list/domain/usecases/get_shopping_list.dart';
import 'package:useva/features/shopping_list/domain/usecases/remove_shopping_item.dart';
import 'package:useva/features/shopping_list/domain/usecases/toggle_shopping_item.dart';
import 'package:useva/features/templates/domain/usecases/create_product_from_template.dart';
import 'package:useva/features/templates/domain/usecases/get_templates.dart';
import 'package:useva/features/templates/domain/usecases/save_as_template.dart';

class _RecordingNotificationService implements NotificationService {
  final Set<int> scheduledIds = {};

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
    scheduledIds.add(id);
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
    scheduledIds.remove(id);
  }

  @override
  Future<void> cancelAllForProduct(List<int> notificationIds) async {
    scheduledIds.removeAll(notificationIds);
  }

  @override
  Future<void> cancelAll() async {
    scheduledIds.clear();
  }
}

void main() {
  late AppDatabase testDb;
  late _RecordingNotificationService fakeNotifications;

  setUp(() async {
    await di.sl.reset();
    testDb = AppDatabase(NativeDatabase.memory());
    fakeNotifications = _RecordingNotificationService();
    di.sl.registerLazySingleton<AppDatabase>(() => testDb);
    di.sl.registerLazySingleton<NotificationService>(() => fakeNotifications);
    await di.init();
  });

  tearDown(() async {
    await testDb.close();
    await di.sl.reset();
  });

  test('Task 14.2: ReminderService respects per-type EXP and PAO toggles in AppSettings',
      () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expFuture = today.add(const Duration(days: 15));
    // Opened 5 months ago + 6M PAO = 1 month from now (future)
    final openedForFuturePao = DateTime(today.year, today.month - 5, today.day);

    final addCubit = di.sl<AddProductCubit>();
    await addCubit.submitProduct(
      name: 'Retinol Night Cream',
      categoryId: 'cat_skincare_beauty',
      expiryDate: expFuture,
      openedDate: openedForFuturePao,
      paoValue: 6,
      paoUnit: PaoUnit.month,
    );
    final product = (addCubit.state as AddProductSuccess).product;
    await addCubit.close();

    final settingsRepo = di.sl<SettingsRepository>();
    final reminderRepo = di.sl<ReminderRepository>();
    final reminderService = di.sl<ReminderService>();

    // Both EXP & PAO enabled initially
    final bothReminders = await reminderRepo.getRemindersForProduct(product.id);
    expect(
      bothReminders.any((r) => r.dateType == ReminderDateType.expiry),
      isTrue,
    );
    expect(
      bothReminders.any((r) => r.dateType == ReminderDateType.pao),
      isTrue,
    );

    // Disable PAO reminders only
    final current = await settingsRepo.getSettings();
    await settingsRepo.saveSettings(current.copyWith(paoRemindersEnabled: false));
    await reminderService.rescheduleAllActiveProducts();

    final expOnly = await reminderRepo.getRemindersForProduct(product.id);
    expect(expOnly, isNotEmpty);
    expect(expOnly.every((r) => r.dateType == ReminderDateType.expiry), isTrue);

    // Disable EXP, enable PAO only
    await settingsRepo.saveSettings(
      current.copyWith(expRemindersEnabled: false, paoRemindersEnabled: true),
    );
    await reminderService.rescheduleAllActiveProducts();

    final paoOnly = await reminderRepo.getRemindersForProduct(product.id);
    expect(paoOnly, isNotEmpty);
    expect(paoOnly.every((r) => r.dateType == ReminderDateType.pao), isTrue);
  });

  test('Task 14.9: Integration flow template -> create product with fresh dates & reminders',
      () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final addCubit = di.sl<AddProductCubit>();
    await addCubit.submitProduct(
      name: 'Micellar Water',
      brand: 'Garnier',
      categoryId: 'cat_skincare_beauty',
      unit: 'ml',
      storageLocation: 'Meja Rias',
      paoValue: 6,
      paoUnit: PaoUnit.month,
      expiryDate: today.add(const Duration(days: 20)),
    );
    final original = (addCubit.state as AddProductSuccess).product;

    // 1. Save as template
    final template = await di.sl<SaveAsTemplate>()(original);
    final storedTemplates = await di.sl<GetTemplates>()();
    expect(storedTemplates.length, equals(1));
    expect(storedTemplates.first.id, equals(template.id));

    // 2. Build fresh draft from template (dates must be null)
    final draft = di.sl<CreateProductFromTemplate>()(template);
    expect(draft.expiryDate, isNull);
    expect(draft.openedDate, isNull);
    expect(draft.purchaseDate, isNull);

    // 3. Submit new product from template with a brand-new EXP date
    final newExp = today.add(const Duration(days: 30));
    await addCubit.submitProduct(
      name: draft.name,
      brand: draft.brand,
      categoryId: draft.categoryId,
      unit: draft.unit,
      storageLocation: draft.storageLocation,
      paoValue: draft.paoValue,
      paoUnit: draft.paoUnit,
      expiryDate: newExp,
    );
    final created = (addCubit.state as AddProductSuccess).product;
    await addCubit.close();

    // Verify both products exist independently and reminders were scheduled for the new one
    final active = await di.sl<GetActiveProducts>()();
    expect(active.length, equals(2));
    expect(created.id, isNot(equals(original.id)));
    final newReminders =
        await di.sl<ReminderRepository>().getRemindersForProduct(created.id);
    expect(newReminders, isNotEmpty);
  });

  test('Task 14.10: Integration flow consumed -> shopping list -> check -> create product',
      () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // 1. Add active product
    final addCubit = di.sl<AddProductCubit>();
    await addCubit.submitProduct(
      name: 'Sabun Cuci Muka',
      brand: 'Cetaphil',
      categoryId: 'cat_personal_care',
      quantity: 1,
      unit: 'botol',
      expiryDate: today.add(const Duration(days: 10)),
    );
    final original = (addCubit.state as AddProductSuccess).product;

    // 2. Mark consumed & add to Shopping List
    await di.sl<MarkProductAsConsumed>()(original);
    final shoppingItem = await di.sl<AddToShoppingList>().fromProduct(original);

    expect(await di.sl<GetActiveProducts>()(), isEmpty);
    final history = await di.sl<GetHistoryProducts>()();
    expect(history.length, equals(1));
    expect(history.first.lifecycleStatus, equals(LifecycleStatus.consumed));

    // 3. Check item as purchased on Shopping List
    final checkedItem = await di.sl<ToggleShoppingItem>()(shoppingItem);
    expect(checkedItem.isChecked, isTrue);

    // 4. Create new product from checked shopping item & clear shopping list
    final draft = di.sl<CreateProductFromShoppingItem>()(checkedItem);
    expect(draft.expiryDate, isNull);
    await addCubit.submitProduct(
      name: draft.name,
      brand: draft.brand,
      categoryId: draft.categoryId,
      quantity: draft.quantity,
      unit: draft.unit,
      expiryDate: today.add(const Duration(days: 60)),
    );
    await di.sl<RemoveShoppingItem>()(checkedItem.id);
    await addCubit.close();

    // Verify new active product exists, history still has consumed original, shopping list is empty
    final activeAfter = await di.sl<GetActiveProducts>()();
    expect(activeAfter.length, equals(1));
    expect(activeAfter.first.name, equals('Sabun Cuci Muka'));
    expect(activeAfter.first.id, isNot(equals(original.id)));
    expect(await di.sl<GetShoppingList>()(), isEmpty);
  });
}

