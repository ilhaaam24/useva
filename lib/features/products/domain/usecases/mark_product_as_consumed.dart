import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../entities/product.dart';
import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';
import '../repositories/product_repository.dart';
import '../services/consumption_duration_service.dart';
import '../services/lifecycle_transition_validator.dart';

class MarkProductAsConsumed {
  final ProductRepository productRepository;
  final ProductEventRepository productEventRepository;
  final ReminderService? reminderService;
  final ConsumptionDurationService durationService;
  final Uuid uuid;

  MarkProductAsConsumed({
    required this.productRepository,
    required this.productEventRepository,
    this.reminderService,
    this.durationService = const ConsumptionDurationService(),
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

    final durationText = durationService.formatDuration(updatedProduct);
    final defaultNote = durationText != null
        ? 'Produk selesai digunakan (durasi pakai: $durationText)'
        : 'Produk selesai digunakan (habis)';

    await productEventRepository.addEvent(
      ProductEvent(
        id: uuid.v4(),
        productId: updatedProduct.id,
        eventType: EventType.consumed,
        eventDate: effectiveConsumedAt,
        note: note ?? defaultNote,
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

