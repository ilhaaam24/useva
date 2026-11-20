import 'package:drift/drift.dart';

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

  @override
  Set<Column> get primaryKey => {id};
}
