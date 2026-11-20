import 'package:drift/drift.dart';
import '../../constants/enums.dart';
import 'categories_table.dart';

@DataClassName('ProductEntry')
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get brand => text().nullable()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get imagePath => text().nullable()();
  RealColumn get quantity => real().nullable()();
  TextColumn get unit => text().nullable()();
  TextColumn get storageLocation => text().nullable()();
  DateTimeColumn get purchaseDate => dateTime().nullable()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  DateTimeColumn get openedDate => dateTime().nullable()();
  IntColumn get paoValue => integer().nullable()();
  TextColumn get paoUnit => textEnum<PaoUnit>().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get lifecycleStatus =>
      textEnum<LifecycleStatus>().withDefault(Constant(LifecycleStatus.stored.name))();
  RealColumn get purchasePrice => real().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt =>
      dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get consumedAt => dateTime().nullable()();
  DateTimeColumn get discardedAt => dateTime().nullable()();
  TextColumn get discardReason => textEnum<DiscardReason>().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
