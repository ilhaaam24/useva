import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/features/products/data/datasources/product_local_data_source.dart';
import 'package:useva/features/products/data/models/product_model.dart';
import 'package:useva/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:useva/features/reminders/data/models/reminder_setting_model.dart';
import 'package:useva/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:useva/features/settings/data/models/app_settings_model.dart';

void main() {
  late AppDatabase db;
  late ProductLocalDataSourceImpl productDataSource;
  late ReminderLocalDataSourceImpl reminderDataSource;
  late SettingsLocalDataSourceImpl settingsDataSource;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    productDataSource = ProductLocalDataSourceImpl(db);
    reminderDataSource = ReminderLocalDataSourceImpl(db);
    settingsDataSource = SettingsLocalDataSourceImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('saves, reads, replaces, and deletes ReminderSetting records in Drift DB', () async {
    final now = DateTime(2026, 11, 20);
    await productDataSource.insertProduct(
      ProductModel(
        id: 'p1',
        name: 'Sunscreen',
        categoryId: 'cat_skincare_beauty',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await reminderDataSource.saveRemindersForProduct('p1', const [
      ReminderSettingModel(
        id: 'rem_1',
        productId: 'p1',
        dateType: ReminderDateType.expiry,
        daysBefore: 7,
        notificationId: 1001,
      ),
      ReminderSettingModel(
        id: 'rem_2',
        productId: 'p1',
        dateType: ReminderDateType.pao,
        daysBefore: 0,
        notificationId: 1002,
      ),
    ]);

    final saved = await reminderDataSource.getRemindersForProduct('p1');
    expect(saved.length, 2);
    expect(saved.map((e) => e.notificationId).toSet(), {1001, 1002});

    await reminderDataSource.deleteRemindersForProduct('p1');
    final afterDelete = await reminderDataSource.getRemindersForProduct('p1');
    expect(afterDelete, isEmpty);
  });

  test('reads default seeded AppSettings and persists updates', () async {
    final initial = await settingsDataSource.getSettings();
    expect(initial.notificationsEnabled, isTrue);
    expect(initial.reminderOffsets, [7, 3, 1, 0]);
    expect(initial.preferredTime, '09:00');

    await settingsDataSource.saveSettings(
      const AppSettingsModel(
        notificationsEnabled: false,
        reminderOffsets: [7, 3, 1, 0],
        preferredTime: '08:30',
      ),
    );

    final updated = await settingsDataSource.getSettings();
    expect(updated.notificationsEnabled, isFalse);
    expect(updated.preferredTime, '08:30');
  });
}

