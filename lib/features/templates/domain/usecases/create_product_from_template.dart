import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../products/domain/entities/product.dart';
import '../entities/product_template.dart';

/// Builds a fresh [Product] pre-filled with reusable fields from [ProductTemplate].
/// Instance-specific dates (purchaseDate, expiryDate, openedDate) are intentionally
/// NOT copied from any previous product and must be supplied/confirmed by the user.
class CreateProductFromTemplate {
  final Uuid uuid;

  CreateProductFromTemplate({Uuid? uuid}) : uuid = uuid ?? const Uuid();

  Product call(
    ProductTemplate template, {
    DateTime? purchaseDate,
    DateTime? expiryDate,
    DateTime? openedDate,
    double? quantity,
    double? purchasePrice,
    String? notes,
  }) {
    final now = DateTime.now();
    final status =
        openedDate != null ? LifecycleStatus.inUse : LifecycleStatus.stored;

    return Product(
      id: uuid.v4(),
      name: template.name,
      brand: template.brand,
      categoryId: template.categoryId,
      imagePath: template.imagePath,
      quantity: quantity,
      unit: template.unit,
      storageLocation: template.storageLocation,
      purchaseDate: purchaseDate,
      expiryDate: expiryDate,
      openedDate: openedDate,
      paoValue: template.paoValue,
      paoUnit: template.paoValue != null ? template.paoUnit : null,
      notes: notes,
      lifecycleStatus: status,
      purchasePrice: purchasePrice,
      createdAt: now,
      updatedAt: now,
    );
  }
}

