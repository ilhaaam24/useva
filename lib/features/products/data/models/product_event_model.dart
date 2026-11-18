import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/product_event.dart';

class ProductEventModel extends ProductEvent {
  const ProductEventModel({
    required super.id,
    required super.productId,
    required super.eventType,
    required super.eventDate,
    super.note,
  });

  factory ProductEventModel.fromEntity(ProductEvent entity) {
    return ProductEventModel(
      id: entity.id,
      productId: entity.productId,
      eventType: entity.eventType,
      eventDate: entity.eventDate,
      note: entity.note,
    );
  }

  factory ProductEventModel.fromEntry(ProductEventEntry entry) {
    return ProductEventModel(
      id: entry.id,
      productId: entry.productId,
      eventType: entry.eventType,
      eventDate: entry.eventDate,
      note: entry.note,
    );
  }

  ProductEventsCompanion toCompanion() {
    return ProductEventsCompanion(
      id: Value(id),
      productId: Value(productId),
      eventType: Value(eventType),
      eventDate: Value(eventDate),
      note: Value(note),
    );
  }
}
