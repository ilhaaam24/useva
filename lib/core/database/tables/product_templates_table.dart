import 'package:drift/drift.dart';

import '../../constants/enums.dart';
import 'categories_table.dart';

@DataClassName('ProductTemplateEntry')
class ProductTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get brand => text().nullable()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get imagePath => text().nullable()();
  TextColumn get unit => text().nullable()();
  TextColumn get storageLocation => text().nullable()();
  IntColumn get paoValue => integer().nullable()();
  TextColumn get paoUnit => textEnum<PaoUnit>().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt =>
      dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}
