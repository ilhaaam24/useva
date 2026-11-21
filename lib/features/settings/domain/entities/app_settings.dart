import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';

class AppSettings extends Equatable {
  static const List<int> defaultOffsets = [7, 3, 1, 0];
  static const List<int> availableOffsets = [14, 7, 3, 1, 0];
  static const String defaultPreferredTime = '09:00';

  final String id;
  final bool notificationsEnabled;
  final List<int> reminderOffsets;
  final String preferredTime;
  final bool hasSeenOnboarding;
  final bool expRemindersEnabled;
  final bool paoRemindersEnabled;
  final AppThemeMode themeMode;

  const AppSettings({
    this.id = 'default',
    this.notificationsEnabled = true,
    this.reminderOffsets = defaultOffsets,
    this.preferredTime = defaultPreferredTime,
    this.hasSeenOnboarding = false,
    this.expRemindersEnabled = true,
    this.paoRemindersEnabled = true,
    this.themeMode = AppThemeMode.system,
  });

  AppSettings copyWith({
    String? id,
    bool? notificationsEnabled,
    List<int>? reminderOffsets,
    String? preferredTime,
    bool? hasSeenOnboarding,
    bool? expRemindersEnabled,
    bool? paoRemindersEnabled,
    AppThemeMode? themeMode,
  }) {
    return AppSettings(
      id: id ?? this.id,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderOffsets: reminderOffsets ?? this.reminderOffsets,
      preferredTime: preferredTime ?? this.preferredTime,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      expRemindersEnabled: expRemindersEnabled ?? this.expRemindersEnabled,
      paoRemindersEnabled: paoRemindersEnabled ?? this.paoRemindersEnabled,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  /// Parses [preferredTime] ("HH:mm") into (hour, minute), falling back to (9, 0).
  (int hour, int minute) get parsedPreferredTime {
    final parts = preferredTime.split(':');
    if (parts.length == 2) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59) {
        return (h, m);
      }
    }
    return (9, 0);
  }

  @override
  List<Object?> get props => [
        id,
        notificationsEnabled,
        reminderOffsets,
        preferredTime,
        hasSeenOnboarding,
        expRemindersEnabled,
        paoRemindersEnabled,
        themeMode,
      ];
}
