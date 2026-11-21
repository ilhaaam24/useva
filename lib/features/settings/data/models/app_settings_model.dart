import 'dart:convert';
import 'package:drift/drift.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/app_settings.dart';

class AppSettingsModel extends AppSettings {
  const AppSettingsModel({
    super.id = 'default',
    super.notificationsEnabled = true,
    super.reminderOffsets = AppSettings.defaultOffsets,
    super.preferredTime = AppSettings.defaultPreferredTime,
    super.hasSeenOnboarding = false,
    super.expRemindersEnabled = true,
    super.paoRemindersEnabled = true,
    super.themeMode = AppThemeMode.system,
  });

  factory AppSettingsModel.fromEntity(AppSettings entity) {
    return AppSettingsModel(
      id: entity.id,
      notificationsEnabled: entity.notificationsEnabled,
      reminderOffsets: entity.reminderOffsets,
      preferredTime: entity.preferredTime,
      hasSeenOnboarding: entity.hasSeenOnboarding,
      expRemindersEnabled: entity.expRemindersEnabled,
      paoRemindersEnabled: entity.paoRemindersEnabled,
      themeMode: entity.themeMode,
    );
  }

  factory AppSettingsModel.fromEntry(AppSettingsEntry entry) {
    List<int> parsedOffsets = AppSettings.defaultOffsets;
    try {
      final decoded = jsonDecode(entry.reminderOffsets);
      if (decoded is List) {
        parsedOffsets = decoded.whereType<num>().map((e) => e.toInt()).toList();
      }
    } catch (_) {
      parsedOffsets = AppSettings.defaultOffsets;
    }

    return AppSettingsModel(
      id: entry.id,
      notificationsEnabled: entry.notificationsEnabled,
      reminderOffsets:
          parsedOffsets.isEmpty ? AppSettings.defaultOffsets : parsedOffsets,
      preferredTime: entry.preferredTime,
      hasSeenOnboarding: entry.hasSeenOnboarding,
      expRemindersEnabled: entry.expRemindersEnabled,
      paoRemindersEnabled: entry.paoRemindersEnabled,
      themeMode: entry.themeMode,
    );
  }

  AppSettingsTableCompanion toCompanion() {
    return AppSettingsTableCompanion(
      id: Value(id),
      notificationsEnabled: Value(notificationsEnabled),
      reminderOffsets: Value(jsonEncode(reminderOffsets)),
      preferredTime: Value(preferredTime),
      hasSeenOnboarding: Value(hasSeenOnboarding),
      expRemindersEnabled: Value(expRemindersEnabled),
      paoRemindersEnabled: Value(paoRemindersEnabled),
      themeMode: Value(themeMode),
    );
  }
}
