import '../entities/reminder_setting.dart';

abstract class ReminderRepository {
  Future<List<ReminderSetting>> getRemindersForProduct(String productId);
  Future<List<ReminderSetting>> getAllReminders();
  Future<void> saveRemindersForProduct(
    String productId,
    List<ReminderSetting> reminders,
  );
  Future<void> deleteRemindersForProduct(String productId);
  Future<void> deleteAllReminders();
}

