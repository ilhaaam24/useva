import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/notification_service.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../domain/repositories/settings_repository.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  final SettingsRepository settingsRepository;
  final NotificationService notificationService;
  final ReminderService reminderService;

  SettingsCubit({
    required this.settingsRepository,
    required this.notificationService,
    required this.reminderService,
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
}

