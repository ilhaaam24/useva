import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_event.dart';
import '../../domain/usecases/add_product_event.dart';
import '../../domain/usecases/get_product_by_id.dart';
import '../../domain/usecases/update_product.dart';
import 'edit_product_state.dart';

class EditProductCubit extends Cubit<EditProductState> {
  final GetProductById getProductById;
  final GetCategories getCategories;
  final UpdateProduct updateProduct;
  final AddProductEvent? addProductEvent;
  final ReminderService? reminderService;
  final Uuid uuid;

  EditProductCubit({
    required this.getProductById,
    required this.getCategories,
    required this.updateProduct,
    this.addProductEvent,
    this.reminderService,
    Uuid? uuid,
  })  : uuid = uuid ?? const Uuid(),
        super(const EditProductInitial());

  Future<void> loadProduct(String productId) async {
    emit(const EditProductLoading());
    try {
      final product = await getProductById(productId);
      if (product == null) {
        emit(const EditProductFailure('Produk tidak ditemukan atau telah dihapus.'));
        return;
      }

      final categories = await getCategories();
      emit(EditProductLoaded(product: product, categories: categories));
    } catch (e) {
      emit(EditProductFailure('Gagal memuat data produk: $e'));
    }
  }

  Future<void> submitUpdate({
    required Product originalProduct,
    required String name,
    required String categoryId,
    String? brand,
    String? imagePath,
    bool clearImagePath = false,
    double? quantity,
    String? unit,
    String? storageLocation,
    double? purchasePrice,
    DateTime? purchaseDate,
    DateTime? expiryDate,
    DateTime? openedDate,
    int? paoValue,
    PaoUnit? paoUnit,
    String? notes,
  }) async {
    final currentState = state;
    final categories = currentState is EditProductLoaded
        ? currentState.categories
        : (currentState is EditProductSubmitting ? currentState.categories : <dynamic>[]);

    if (currentState is EditProductLoaded) {
      emit(EditProductSubmitting(product: originalProduct, categories: currentState.categories));
    }

    try {
      final trimmedName = name.trim();
      if (trimmedName.isEmpty) {
        emit(EditProductFailure(
          'Nama produk tidak boleh kosong',
          product: originalProduct,
          categories: categories.cast(),
        ));
        return;
      }

      // Automatically transition stored to inUse if openedDate is set
      var status = originalProduct.lifecycleStatus;
      if (status == LifecycleStatus.stored && openedDate != null) {
        status = LifecycleStatus.inUse;
      } else if (status == LifecycleStatus.inUse && openedDate == null) {
        status = LifecycleStatus.stored;
      }

      final updatedProduct = originalProduct.copyWith(
        name: trimmedName,
        categoryId: categoryId.trim(),
        brand: brand?.trim().isEmpty == true ? null : brand?.trim(),
        imagePath: imagePath,
        clearImagePath: clearImagePath,
        quantity: quantity,
        unit: unit?.trim().isEmpty == true ? null : unit?.trim(),
        storageLocation:
            storageLocation?.trim().isEmpty == true ? null : storageLocation?.trim(),
        purchasePrice: purchasePrice,
        purchaseDate: purchaseDate,
        expiryDate: expiryDate,
        openedDate: openedDate,
        paoValue: paoValue,
        paoUnit: paoValue != null ? paoUnit : null,
        notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
        lifecycleStatus: status,
        updatedAt: DateTime.now(),
      );

      await updateProduct(updatedProduct);

      if (addProductEvent != null) {
        try {
          await addProductEvent!(
            ProductEvent(
              id: uuid.v4(),
              productId: updatedProduct.id,
              eventType: EventType.updated,
              eventDate: DateTime.now(),
              note: 'Informasi produk diperbarui',
            ),
          );
        } catch (_) {}
      }

      if (reminderService != null) {
        try {
          await reminderService!.rescheduleRemindersForProduct(updatedProduct);
        } catch (_) {}
      }

      emit(EditProductSuccess(updatedProduct));
    } catch (e) {
      emit(EditProductFailure(
        'Gagal memperbarui produk: $e',
        product: originalProduct,
        categories: categories.cast(),
      ));
    }
  }
}

