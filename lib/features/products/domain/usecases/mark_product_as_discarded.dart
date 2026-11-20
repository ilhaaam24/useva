import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../entities/product.dart';
import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';
import '../repositories/product_repository.dart';
import '../services/lifecycle_transition_validator.dart';

class MarkProductAsDiscarded {
  final ProductRepository productRepository;
  final ProductEventRepository productEventRepository;
  final Uuid uuid;

  MarkProductAsDiscarded({
    required this.productRepository,
    required this.productEventRepository,
    Uuid? uuid,
  }) : uuid = uuid ?? const Uuid();

  Future<Product> call(
    Product product, {
    DateTime? discardedAt,
    String? note,
  }) async {
    LifecycleTransitionValidator.validate(
      product.lifecycleStatus,
      LifecycleStatus.discarded,
    );

    final effectiveDiscardedAt = discardedAt ?? DateTime.now();

    final updatedProduct = product.copyWith(
      lifecycleStatus: LifecycleStatus.discarded,
      discardedAt: effectiveDiscardedAt,
      updatedAt: effectiveDiscardedAt,
    );

    await productRepository.updateProduct(updatedProduct);

    await productEventRepository.addEvent(
      ProductEvent(
        id: uuid.v4(),
        productId: updatedProduct.id,
        eventType: EventType.discarded,
        eventDate: effectiveDiscardedAt,
        note: note ?? 'Produk dibuang',
      ),
    );

    return updatedProduct;
  }
}

