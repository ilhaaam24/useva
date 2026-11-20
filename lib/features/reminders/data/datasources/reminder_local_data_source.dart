import '../../../../core/database/app_database.dart';
import '../models/reminder_setting_model.dart';

abstract class ReminderLocalDataSource {
  Future<List<ReminderSettingModel>> getRemindersForProduct(String productId);
  Future<List<ReminderSettingModel>> getAllReminders();
  Future<void> saveRemindersForProduct(
    String productId,
    List<ReminderSettingModel> reminders,
  );
  Future<void> deleteRemindersForProduct(String productId);
  Future<void> deleteAllReminders();
}

class ReminderLocalDataSourceImpl implements ReminderLocalDataSource {
  final AppDatabase db;

  ReminderLocalDataSourceImpl(this.db);

  @override
  Future<List<ReminderSettingModel>> getRemindersForProduct(
    String productId,
  ) async {
    final query = db.select(db.reminderSettings)
      ..where((t) => t.productId.equals(productId));
    final entries = await query.get();
    return entries.map(ReminderSettingModel.fromEntry).toList();
  }

  @override
  Future<List<ReminderSettingModel>> getAllReminders() async {
    final entries = await db.select(db.reminderSettings).get();
    return entries.map(ReminderSettingModel.fromEntry).toList();
  }

  @override
  Future<void> saveRemindersForProduct(
    String productId,
    List<ReminderSettingModel> reminders,
  ) async {
    await db.transaction(() async {
      await (db.delete(db.reminderSettings)
            ..where((t) => t.productId.equals(productId)))
          .go();
      for (final reminder in reminders) {
        await db.into(db.reminderSettings).insert(reminder.toCompanion());
      }
    });
  }

  @override
  Future<void> deleteRemindersForProduct(String productId) async {
    await (db.delete(db.reminderSettings)
          ..where((t) => t.productId.equals(productId)))
        .go();
  }

  @override
  Future<void> deleteAllReminders() async {
    await db.delete(db.reminderSettings).go();
  }
}

