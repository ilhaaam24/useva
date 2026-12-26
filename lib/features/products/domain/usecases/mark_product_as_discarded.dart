import 'package:uuid/uuid.dart';

import '../../../../core/constants/enums.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../entities/product.dart';
import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';
import '../repositories/product_repository.dart';
import '../services/lifecycle_transition_validator.dart';

class MarkProductAsDiscarded {
  final ProductRepository productRepository;
  final ProductEventRepository productEventRepository;
  final ReminderService? reminderService;
  final Uuid uuid;

  MarkProductAsDiscarded({
    required this.productRepository,
    required this.productEventRepository,
    this.reminderService,
    Uuid? uuid,
  }) : uuid = uuid ?? const Uuid();

  Future<Product> call(
    Product product, {
    DateTime? discardedAt,
    DiscardReason? reason,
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
      discardReason: reason,
      updatedAt: effectiveDiscardedAt,
    );

    await productRepository.updateProduct(updatedProduct);

    final defaultNote = reason != null
        ? 'Product discarded (Reason: ${reason.displayName})'
        : 'Product discarded';

    await productEventRepository.addEvent(
      ProductEvent(
        id: uuid.v4(),
        productId: updatedProduct.id,
        eventType: EventType.discarded,
        eventDate: effectiveDiscardedAt,
        note: (note != null && note.trim().isNotEmpty) ? note.trim() : defaultNote,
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
