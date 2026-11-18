import 'package:drift/drift.dart';
import '../../constants/enums.dart';
import 'products_table.dart';

@DataClassName('ProductEventEntry')
class ProductEvents extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get eventType => textEnum<EventType>()();
  DateTimeColumn get eventDate =>
      dateTime().clientDefault(() => DateTime.now())();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
