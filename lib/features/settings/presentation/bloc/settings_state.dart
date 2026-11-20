import 'package:equatable/equatable.dart';
import '../../domain/entities/app_settings.dart';

abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

class SettingsLoaded extends SettingsState {
  final AppSettings settings;
  final bool permissionDenied;
  final bool isUpdating;
  final String? feedbackMessage;

  const SettingsLoaded({
    required this.settings,
    this.permissionDenied = false,
    this.isUpdating = false,
    this.feedbackMessage,
  });

  SettingsLoaded copyWith({
    AppSettings? settings,
    bool? permissionDenied,
    bool? isUpdating,
    String? feedbackMessage,
    bool clearFeedbackMessage = false,
  }) {
    return SettingsLoaded(
      settings: settings ?? this.settings,
      permissionDenied: permissionDenied ?? this.permissionDenied,
      isUpdating: isUpdating ?? this.isUpdating,
      feedbackMessage:
          clearFeedbackMessage ? null : (feedbackMessage ?? this.feedbackMessage),
    );
  }

  @override
  List<Object?> get props => [
        settings,
        permissionDenied,
        isUpdating,
        feedbackMessage,
      ];
}

class SettingsError extends SettingsState {
  final String message;

  const SettingsError(this.message);

  @override
  List<Object?> get props => [message];
}

