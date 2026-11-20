import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../entities/product.dart';
import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';
import '../repositories/product_repository.dart';
import '../services/date_calculation_service.dart';
import '../services/lifecycle_transition_validator.dart';

class MarkProductAsOpened {
  final ProductRepository productRepository;
  final ProductEventRepository productEventRepository;
  final DateCalculationService dateCalculationService;
  final ReminderService? reminderService;
  final Uuid uuid;

  MarkProductAsOpened({
    required this.productRepository,
    required this.productEventRepository,
    this.dateCalculationService = const DateCalculationService(),
    this.reminderService,
    Uuid? uuid,
  }) : uuid = uuid ?? const Uuid();

  Future<Product> call(
    Product product, {
    DateTime? openedDate,
    DateTime? now,
    String? note,
  }) async {
    LifecycleTransitionValidator.validate(
      product.lifecycleStatus,
      LifecycleStatus.inUse,
    );

    final currentTime = now ?? DateTime.now();
    final effectiveOpenedDate = openedDate != null
        ? DateTime(openedDate.year, openedDate.month, openedDate.day)
        : DateTime(currentTime.year, currentTime.month, currentTime.day);

    final updatedProduct = product.copyWith(
      lifecycleStatus: LifecycleStatus.inUse,
      openedDate: effectiveOpenedDate,
      updatedAt: currentTime,
    );

    // Recalculate PAO end date if PAO duration exists
    final paoEndDate =
        dateCalculationService.calculatePaoEndDateForProduct(updatedProduct);

    await productRepository.updateProduct(updatedProduct);

    final eventNote = note ??
        (paoEndDate != null
            ? 'Produk mulai dibuka (PAO berakhir ${_formatIsoDate(paoEndDate)})'
            : 'Produk mulai dibuka');

    await productEventRepository.addEvent(
      ProductEvent(
        id: uuid.v4(),
        productId: updatedProduct.id,
        eventType: EventType.opened,
        eventDate: effectiveOpenedDate,
        note: eventNote,
      ),
    );

    if (reminderService != null) {
      try {
        await reminderService!.rescheduleRemindersForProduct(updatedProduct);
      } catch (_) {}
    }

    return updatedProduct;
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$d/$m/$y';
  }
}

