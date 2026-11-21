import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/enums.dart';
import '../../domain/repositories/settings_repository.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({ThemeMode initialMode = ThemeMode.system}) : super(initialMode);

  static ThemeMode toFlutterThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  void setAppThemeMode(AppThemeMode mode) {
    emit(toFlutterThemeMode(mode));
  }

  Future<void> loadFromRepository(SettingsRepository repository) async {
    try {
      final settings = await repository.getSettings();
      emit(toFlutterThemeMode(settings.themeMode));
    } catch (_) {}
  }
}

