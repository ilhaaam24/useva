import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../entities/product.dart';
import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';
import '../repositories/product_repository.dart';
import '../services/lifecycle_transition_validator.dart';

class MarkProductAsConsumed {
  final ProductRepository productRepository;
  final ProductEventRepository productEventRepository;
  final ReminderService? reminderService;
  final Uuid uuid;

  MarkProductAsConsumed({
    required this.productRepository,
    required this.productEventRepository,
    this.reminderService,
    Uuid? uuid,
  }) : uuid = uuid ?? const Uuid();

  Future<Product> call(
    Product product, {
    DateTime? consumedAt,
    String? note,
  }) async {
    LifecycleTransitionValidator.validate(
      product.lifecycleStatus,
      LifecycleStatus.consumed,
    );

    final effectiveConsumedAt = consumedAt ?? DateTime.now();

    final updatedProduct = product.copyWith(
      lifecycleStatus: LifecycleStatus.consumed,
      consumedAt: effectiveConsumedAt,
      updatedAt: effectiveConsumedAt,
    );

    await productRepository.updateProduct(updatedProduct);

    await productEventRepository.addEvent(
      ProductEvent(
        id: uuid.v4(),
        productId: updatedProduct.id,
        eventType: EventType.consumed,
        eventDate: effectiveConsumedAt,
        note: note ?? 'Produk selesai digunakan (habis)',
      ),
    );

    if (reminderService != null) {
      try {
        await reminderService!.cancelRemindersForProduct(updatedProduct.id);
      } catch (_) {}
    }

    return updatedProduct;
  }
}

