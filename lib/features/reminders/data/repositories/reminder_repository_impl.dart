import '../../domain/entities/reminder_setting.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/reminder_local_data_source.dart';
import '../models/reminder_setting_model.dart';

class ReminderRepositoryImpl implements ReminderRepository {
  final ReminderLocalDataSource localDataSource;

  ReminderRepositoryImpl(this.localDataSource);

  @override
  Future<List<ReminderSetting>> getRemindersForProduct(String productId) async {
    return localDataSource.getRemindersForProduct(productId);
  }

  @override
  Future<List<ReminderSetting>> getAllReminders() async {
    return localDataSource.getAllReminders();
  }

  @override
  Future<void> saveRemindersForProduct(
    String productId,
    List<ReminderSetting> reminders,
  ) async {
    final models = reminders.map(ReminderSettingModel.fromEntity).toList();
    await localDataSource.saveRemindersForProduct(productId, models);
  }

  @override
  Future<void> deleteRemindersForProduct(String productId) async {
    await localDataSource.deleteRemindersForProduct(productId);
  }

  @override
  Future<void> deleteAllReminders() async {
    await localDataSource.deleteAllReminders();
  }
}

