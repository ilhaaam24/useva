import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../entities/product.dart';
import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';
import '../repositories/product_repository.dart';

class DecreaseProductQuantity {
  final ProductRepository productRepository;
  final ProductEventRepository productEventRepository;
  final Uuid uuid;

  DecreaseProductQuantity({
    required this.productRepository,
    required this.productEventRepository,
    Uuid? uuid,
  }) : uuid = uuid ?? const Uuid();

  static String formatQuantity(double value) {
    if (value % 1 == 0) {
      return value.toInt().toString();
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  Future<Product> call(
    Product product, {
    required double usedAmount,
    DateTime? timestamp,
  }) async {
    if (!product.isActive) {
      throw ArgumentError('Jumlah hanya dapat dikurangi untuk produk aktif.');
    }

    final currentQty = product.quantity;
    if (currentQty == null || currentQty <= 0) {
      throw ArgumentError('Produk belum memiliki jumlah yang dapat dikurangi.');
    }

    if (usedAmount <= 0) {
      throw ArgumentError('Jumlah yang digunakan harus lebih dari 0.');
    }

    if (usedAmount > currentQty) {
      throw ArgumentError('Jumlah yang digunakan melebihi sisa stok saat ini.');
    }

    final now = timestamp ?? DateTime.now();
    final remaining = double.parse(
      (currentQty - usedAmount).clamp(0.0, currentQty).toStringAsFixed(4),
    );

    final updatedProduct = product.copyWith(
      quantity: remaining,
      updatedAt: now,
    );

    await productRepository.updateProduct(updatedProduct);

    final unitLabel =
        (product.unit != null && product.unit!.trim().isNotEmpty)
            ? ' ${product.unit!.trim()}'
            : '';
    final usedText = formatQuantity(usedAmount);
    final remText = formatQuantity(remaining);

    await productEventRepository.addEvent(
      ProductEvent(
        id: uuid.v4(),
        productId: updatedProduct.id,
        eventType: EventType.updated,
        eventDate: now,
        note: 'Jumlah berkurang $usedText$unitLabel (sisa $remText$unitLabel)',
      ),
    );

    return updatedProduct;
  }
}

