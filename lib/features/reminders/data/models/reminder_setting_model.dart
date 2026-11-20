import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/reminder_setting.dart';

class ReminderSettingModel extends ReminderSetting {
  const ReminderSettingModel({
    required super.id,
    required super.productId,
    required super.dateType,
    required super.daysBefore,
    super.isEnabled = true,
    required super.notificationId,
  });

  factory ReminderSettingModel.fromEntity(ReminderSetting entity) {
    return ReminderSettingModel(
      id: entity.id,
      productId: entity.productId,
      dateType: entity.dateType,
      daysBefore: entity.daysBefore,
      isEnabled: entity.isEnabled,
      notificationId: entity.notificationId,
    );
  }

  factory ReminderSettingModel.fromEntry(ReminderSettingEntry entry) {
    return ReminderSettingModel(
      id: entry.id,
      productId: entry.productId,
      dateType: entry.dateType,
      daysBefore: entry.daysBefore,
      isEnabled: entry.isEnabled,
      notificationId: entry.notificationId,
    );
  }

  ReminderSettingsCompanion toCompanion() {
    return ReminderSettingsCompanion(
      id: Value(id),
      productId: Value(productId),
      dateType: Value(dateType),
      daysBefore: Value(daysBefore),
      isEnabled: Value(isEnabled),
      notificationId: Value(notificationId),
    );
  }
}

