import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../products/domain/entities/product.dart';
import '../entities/shopping_list_item.dart';

/// Builds a fresh [Product] pre-filled from a purchased [ShoppingListItem].
/// Dates (purchaseDate, expiryDate, openedDate) default to null so the user
/// can confirm/enter them in the Add Product form.
class CreateProductFromShoppingItem {
  final Uuid uuid;

  CreateProductFromShoppingItem({Uuid? uuid}) : uuid = uuid ?? const Uuid();

  Product call(
    ShoppingListItem item, {
    DateTime? purchaseDate,
    DateTime? expiryDate,
    DateTime? openedDate,
    int? paoValue,
    PaoUnit? paoUnit,
    String? storageLocation,
    double? purchasePrice,
    String? notes,
  }) {
    final now = DateTime.now();
    final status =
        openedDate != null ? LifecycleStatus.inUse : LifecycleStatus.stored;

    return Product(
      id: uuid.v4(),
      name: item.name,
      brand: item.brand,
      categoryId: item.categoryId,
      quantity: item.quantity,
      unit: item.unit,
      storageLocation: storageLocation,
      purchaseDate: purchaseDate,
      expiryDate: expiryDate,
      openedDate: openedDate,
      paoValue: paoValue,
      paoUnit: paoValue != null ? (paoUnit ?? PaoUnit.month) : null,
      notes: notes,
      lifecycleStatus: status,
      purchasePrice: purchasePrice,
      createdAt: now,
      updatedAt: now,
    );
  }
}

