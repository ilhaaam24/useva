import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_data_source.dart';
import '../models/app_settings_model.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsLocalDataSource localDataSource;

  SettingsRepositoryImpl(this.localDataSource);

  @override
  Future<AppSettings> getSettings() async {
    return localDataSource.getSettings();
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await localDataSource.saveSettings(AppSettingsModel.fromEntity(settings));
  }
}

