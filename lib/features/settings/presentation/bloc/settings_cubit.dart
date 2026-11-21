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
      emit(
        SettingsLoaded(
          settings: settings,
          permissionDenied: false,
        ),
      );
    } catch (e) {
      emit(SettingsError('Gagal memuat pengaturan: $e'));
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
                  'Izin notifikasi ditolak. Reminder tidak bisa aktif tanpa izin notifikasi.',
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
            feedbackMessage: 'Pengingat notifikasi diaktifkan.',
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
            feedbackMessage: 'Pengingat notifikasi dinonaktifkan.',
          ),
        );
      }
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Gagal memperbarui pengaturan notifikasi: $e',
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
              ? 'Pengingat EXP diaktifkan.'
              : 'Pengingat EXP dinonaktifkan.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Gagal memperbarui pengingat EXP: $e',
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
              ? 'Pengingat PAO diaktifkan.'
              : 'Pengingat PAO dinonaktifkan.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Gagal memperbarui pengingat PAO: $e',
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
            feedbackMessage: 'Minimal pilih 1 jadwal pengingat.',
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
          feedbackMessage: 'Jadwal pengingat diperbarui.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Gagal memperbarui jadwal pengingat: $e',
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
          feedbackMessage: 'Waktu pengingat diubah ke $formatted.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Gagal memperbarui waktu pengingat: $e',
        ),
      );
    }
  }

  Future<void> updateThemeMode(AppThemeMode mode) async {
    final current = state;
    if (current is! SettingsLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedbackMessage: true));
    try {
      final updated = current.settings.copyWith(themeMode: mode);
      await settingsRepository.saveSettings(updated);
      themeCubit?.setAppThemeMode(mode);
      emit(
        current.copyWith(
          settings: updated,
          isUpdating: false,
          feedbackMessage: 'Tema diubah ke ${mode.displayName}.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isUpdating: false,
          feedbackMessage: 'Gagal memperbarui tema: $e',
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
                ? 'Cadangan JSON berhasil dibuat.'
                : 'Data JSON cadangan siap disalin.',
          ),
        );
      }
      return result;
    } catch (e) {
      if (state is SettingsLoaded) {
        emit(
          (state as SettingsLoaded).copyWith(
            isUpdating: false,
            feedbackMessage: 'Gagal membuat cadangan: $e',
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
                'Berhasil memulihkan ${result.productsImported} produk, ${result.templatesImported} template, dan ${result.shoppingItemsImported} item belanja.',
          ),
        );
      }
      return result;
    } catch (e) {
      if (state is SettingsLoaded) {
        emit(
          (state as SettingsLoaded).copyWith(
            isUpdating: false,
            feedbackMessage: 'Gagal memulihkan cadangan: $e',
          ),
        );
      }
      return null;
    }
  }
}
