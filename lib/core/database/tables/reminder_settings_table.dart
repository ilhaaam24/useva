import 'package:drift/drift.dart';
import '../../constants/enums.dart';
import 'products_table.dart';

@DataClassName('ReminderSettingEntry')
class ReminderSettings extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get dateType => textEnum<ReminderDateType>()();
  IntColumn get daysBefore => integer()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get notificationId => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
