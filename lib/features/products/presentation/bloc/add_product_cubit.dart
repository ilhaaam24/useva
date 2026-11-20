import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_event.dart';
import '../../domain/usecases/add_product.dart';
import '../../domain/usecases/add_product_event.dart';
import 'add_product_state.dart';

class AddProductCubit extends Cubit<AddProductState> {
  final AddProduct addProduct;
  final AddProductEvent? addProductEvent;
  final ReminderService? reminderService;
  final Uuid uuid;

  AddProductCubit({
    required this.addProduct,
    this.addProductEvent,
    this.reminderService,
    Uuid? uuid,
  })  : uuid = uuid ?? const Uuid(),
        super(const AddProductInitial());

  Future<void> submitProduct({
    required String name,
    required String categoryId,
    String? brand,
    String? imagePath,
    double? quantity,
    String? unit,
    String? storageLocation,
    DateTime? purchaseDate,
    DateTime? expiryDate,
    DateTime? openedDate,
    int? paoValue,
    PaoUnit? paoUnit,
    String? notes,
    double? purchasePrice,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      emit(const AddProductFailure('Nama produk tidak boleh kosong.'));
      return;
    }

    if (categoryId.trim().isEmpty) {
      emit(const AddProductFailure('Kategori produk harus dipilih.'));
      return;
    }

    if (purchaseDate != null && expiryDate != null) {
      if (expiryDate.isBefore(purchaseDate)) {
        emit(const AddProductFailure(
            'Tanggal EXP tidak boleh sebelum tanggal pembelian.'));
        return;
      }
    }

    if (purchaseDate != null && openedDate != null) {
      if (openedDate.isBefore(purchaseDate)) {
        emit(const AddProductFailure(
            'Tanggal dibuka tidak boleh sebelum tanggal pembelian.'));
        return;
      }
    }

    if (paoValue != null && paoValue <= 0) {
      emit(const AddProductFailure('Durasi PAO harus lebih dari 0.'));
      return;
    }

    emit(const AddProductLoading());

    try {
      final now = DateTime.now();
      final status = openedDate != null
          ? LifecycleStatus.inUse
          : LifecycleStatus.stored;

      final product = Product(
        id: uuid.v4(),
        name: trimmedName,
        brand: brand?.trim().isEmpty ?? true ? null : brand?.trim(),
        categoryId: categoryId,
        imagePath: imagePath,
        quantity: quantity,
        unit: unit?.trim().isEmpty ?? true ? null : unit?.trim(),
        storageLocation:
            storageLocation?.trim().isEmpty ?? true ? null : storageLocation?.trim(),
        purchaseDate: purchaseDate,
        expiryDate: expiryDate,
        openedDate: openedDate,
        paoValue: paoValue,
        paoUnit: paoValue != null ? (paoUnit ?? PaoUnit.month) : null,
        notes: notes?.trim().isEmpty ?? true ? null : notes?.trim(),
        lifecycleStatus: status,
        purchasePrice: purchasePrice,
        createdAt: now,
        updatedAt: now,
      );

      await addProduct(product);

      if (addProductEvent != null) {
        try {
          await addProductEvent!(
            ProductEvent(
              id: uuid.v4(),
              productId: product.id,
              eventType: EventType.created,
              eventDate: now,
              note: 'Produk ditambahkan',
            ),
          );
        } catch (_) {}
      }

      if (reminderService != null) {
        try {
          await reminderService!.scheduleRemindersForProduct(product);
        } catch (_) {}
      }

      emit(AddProductSuccess(product));
    } catch (e) {
      emit(AddProductFailure('Gagal menyimpan produk: ${e.toString()}'));
    }
  }

  void reset() {
    emit(const AddProductInitial());
  }
}

