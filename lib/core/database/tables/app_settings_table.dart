import 'package:drift/drift.dart';
import '../../constants/enums.dart';

@DataClassName('AppSettingsEntry')
class AppSettingsTable extends Table {
  TextColumn get id => text()();
  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get reminderOffsets =>
      text().withDefault(const Constant('[7, 3, 1, 0]'))();
  TextColumn get preferredTime =>
      text().withDefault(const Constant('09:00'))();
  BoolColumn get hasSeenOnboarding =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get expRemindersEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get paoRemindersEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get themeMode => textEnum<AppThemeMode>()
      .withDefault(Constant(AppThemeMode.system.name))();

  @override
  Set<Column> get primaryKey => {id};
}
