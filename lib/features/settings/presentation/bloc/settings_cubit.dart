import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/services/notification_service.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/services/backup_service.dart';
import 'settings_state.dart';
import 'theme_cubit.dart';

class SettingsCubit extends Cubit<SettingsState> {
  final SettingsRepository settingsRepository;
  final NotificationService notificationService;
  final ReminderService reminderService;
  final ThemeCubit? themeCubit;
  final BackupService? backupService;

  SettingsCubit({
    required this.settingsRepository,
    required this.notificationService,
    required this.reminderService,
    this.themeCubit,
    this.backupService,
  }) : super(const SettingsLoading());

  Future<void> loadSettings() async {
    emit(const SettingsLoading());
    try {
      final settings = await settingsRepository.getSettings();
      themeCubit?.setAppThemeMode(settings.themeMode);
      emit(
        SettingsLoaded(
          settings: settings,
          permissionDenied: false,
        ),
      );
    } catch (e) {
      emit(SettingsError('Failed to load settings: $e'));
    }
  }

  Future<void> toggleNotifications(bool enabled) async {
    final current = state;
    if (current is! SettingsLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));

    try {
      if (enabled) {
        final granted = await notificationService.requestPermissions();
        if (!granted) {
          final updatedSettings = current.settings.copyWith(
            notificationsEnabled: false,
          );
          await settingsRepository.saveSettings(updatedSettings);
          emit(
            SettingsLoaded(
              settings: updatedSettings,
              permissionDenied: true,
              isUpdating: false,
              feedbackMessage:
                  'Notification permission denied. Reminders cannot be enabled without notification permission.',
            ),
          );
          return;
        }

        final updatedSettings = current.settings.copyWith(
          notificationsEnabled: true,
        );
        await settingsRepository.saveSettings(updatedSettings);
        await reminderService.rescheduleAllActiveProducts();

        emit(
          SettingsLoaded(
            settings: updatedSettings,
            permissionDenied: false,
            isUpdating: false,
            feedbackMessage: 'Notification reminders enabled.',
          ),
        );
      } else {
        final updatedSettings = current.settings.copyWith(
          notificationsEnabled: false,
        );
        await settingsRepository.saveSettings(updatedSettings);
        await reminderService.cancelAllReminders();

        emit(
          SettingsLoaded(
            settings: updatedSettings,
            permissionDenied: false,
            isUpdating: false,
            feedbackMessage: 'Notification reminders disabled.',
          ),
        );
      }
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Failed to update notification settings: $e',
        ),
      );
    }
  }

  Future<void> toggleExpReminders(bool enabled) async {
    final current = state;
    if (current is! SettingsLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    try {
      final updated = current.settings.copyWith(expRemindersEnabled: enabled);
      await settingsRepository.saveSettings(updated);
      if (updated.notificationsEnabled) {
        await reminderService.rescheduleAllActiveProducts();
      }
      emit(
        current.copyWith(
          settings: updated,
          isUpdating: false,
          feedbackMessage: enabled
              ? 'EXP reminders enabled.'
              : 'EXP reminders disabled.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Failed to update EXP reminders: $e',
        ),
      );
    }
  }

  Future<void> togglePaoReminders(bool enabled) async {
    final current = state;
    if (current is! SettingsLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    try {
      final updated = current.settings.copyWith(paoRemindersEnabled: enabled);
      await settingsRepository.saveSettings(updated);
      if (updated.notificationsEnabled) {
        await reminderService.rescheduleAllActiveProducts();
      }
      emit(
        current.copyWith(
          settings: updated,
          isUpdating: false,
          feedbackMessage: enabled
              ? 'PAO reminders enabled.'
              : 'PAO reminders disabled.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Failed to update PAO reminders: $e',
        ),
      );
    }
  }

  Future<void> toggleReminderOffset(int daysBefore) async {
    final current = state;
    if (current is! SettingsLoaded) return;

    final nextOffsets = List<int>.from(current.settings.reminderOffsets);
    if (nextOffsets.contains(daysBefore)) {
      if (nextOffsets.length <= 1) {
        emit(
          current.copyWith(
            feedbackMessage: 'Select at least 1 reminder schedule.',
          ),
        );
        return;
      }
      nextOffsets.remove(daysBefore);
    } else {
      nextOffsets.add(daysBefore);
    }
    nextOffsets.sort((a, b) => b.compareTo(a));

    emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    try {
      final updated = current.settings.copyWith(reminderOffsets: nextOffsets);
      await settingsRepository.saveSettings(updated);
      if (updated.notificationsEnabled) {
        await reminderService.rescheduleAllActiveProducts();
      }
      emit(
        current.copyWith(
          settings: updated,
          isUpdating: false,
          feedbackMessage: 'Reminder schedule updated.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Failed to update reminder schedule: $e',
        ),
      );
    }
  }

  Future<void> updatePreferredTime(int hour, int minute) async {
    final current = state;
    if (current is! SettingsLoaded) return;

    final formatted =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

    emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    try {
      final updated = current.settings.copyWith(preferredTime: formatted);
      await settingsRepository.saveSettings(updated);
      if (updated.notificationsEnabled) {
        await reminderService.rescheduleAllActiveProducts();
      }
      emit(
        current.copyWith(
          settings: updated,
          isUpdating: false,
          feedbackMessage: 'Reminder time changed to $formatted.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Failed to update reminder time: $e',
        ),
      );
    }
  }

  Future<void> updateThemeMode(AppThemeMode mode) async {
    final current = state;
    if (current is! SettingsLoaded) return;

    final updated = current.settings.copyWith(themeMode: mode);
    themeCubit?.setAppThemeMode(mode);
    emit(
      current.copyWith(
        settings: updated,
        isUpdating: true,
        clearFeedbackMessage: true,
      ),
    );
    try {
      await settingsRepository.saveSettings(updated);
      emit(
        current.copyWith(
          settings: updated,
          isUpdating: false,
          feedbackMessage: 'Theme changed to ${mode.displayName}.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          settings: updated,
          isUpdating: false,
          feedbackMessage: 'Theme applied, but failed to save: $e',
        ),
      );
    }
  }

  Future<void> sendTestNotification() async {
    final current = state;
    if (current is! SettingsLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    try {
      final granted = await notificationService.requestPermissions();
      if (!granted) {
        emit(
          current.copyWith(
            permissionDenied: true,
            isUpdating: false,
            feedbackMessage:
                'Notification permission denied. Enable notifications in your device settings.',
          ),
        );
        return;
      }

      await notificationService.showInstantNotification(
        id: 999999,
        title: 'Useva Reminders Active',
        body: 'Notifications are working properly on your device.',
      );

      emit(
        current.copyWith(
          permissionDenied: false,
          isUpdating: false,
          feedbackMessage: 'Test notification sent.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Failed to send test notification: $e',
        ),
      );
    }
  }

  Future<BackupExportResult?> exportBackup() async {
    final current = state;
    if (backupService == null) return null;
    if (current is SettingsLoaded) {
      emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    }
    try {
      final result = await backupService!.exportToFile();
      if (state is SettingsLoaded) {
        emit(
          (state as SettingsLoaded).copyWith(
            isUpdating: false,
            feedbackMessage: result.filePath != null
                ? 'JSON backup created.'
                : 'Backup JSON is ready to copy.',
          ),
        );
      }
      return result;
    } catch (e) {
      if (state is SettingsLoaded) {
        emit(
          (state as SettingsLoaded).copyWith(
            isUpdating: false,
            feedbackMessage: 'Failed to create backup: $e',
          ),
        );
      }
      return null;
    }
  }

  Future<BackupImportResult?> importBackup(String rawJson) async {
    final current = state;
    if (backupService == null) return null;
    if (current is SettingsLoaded) {
      emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    }
    try {
      final result = await backupService!.importFromJson(rawJson);
      if (current is SettingsLoaded && current.settings.notificationsEnabled) {
        await reminderService.rescheduleAllActiveProducts();
      }
      if (state is SettingsLoaded) {
        emit(
          (state as SettingsLoaded).copyWith(
            isUpdating: false,
            feedbackMessage:
                'Restored ${result.productsImported} products, ${result.templatesImported} templates, and ${result.shoppingItemsImported} shopping items.',
          ),
        );
      }
      return result;
    } catch (e) {
      if (state is SettingsLoaded) {
        emit(
          (state as SettingsLoaded).copyWith(
            isUpdating: false,
            feedbackMessage: 'Failed to restore backup: $e',
          ),
        );
      }
      return null;
    }
  }
}
