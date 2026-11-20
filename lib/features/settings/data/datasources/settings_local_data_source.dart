import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/app_settings_model.dart';

abstract class SettingsLocalDataSource {
  Future<AppSettingsModel> getSettings();
  Future<void> saveSettings(AppSettingsModel settings);
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  final AppDatabase db;

  SettingsLocalDataSourceImpl(this.db);

  @override
  Future<AppSettingsModel> getSettings() async {
    final query = db.select(db.appSettingsTable)
      ..where((t) => t.id.equals('default'));
    final entry = await query.getSingleOrNull();
    if (entry == null) {
      return const AppSettingsModel();
    }
    return AppSettingsModel.fromEntry(entry);
  }

  @override
  Future<void> saveSettings(AppSettingsModel settings) async {
    await db
        .into(db.appSettingsTable)
        .insert(settings.toCompanion(), mode: InsertMode.insertOrReplace);
  }
}

