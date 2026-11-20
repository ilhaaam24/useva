import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/enums.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../../shopping_list/domain/usecases/add_to_shopping_list.dart';
import '../../../templates/domain/entities/product_template.dart';
import '../../../templates/domain/usecases/save_as_template.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_event.dart';
import '../../domain/usecases/decrease_product_quantity.dart';
import '../../domain/usecases/delete_product.dart';
import '../../domain/usecases/get_product_by_id.dart';
import '../../domain/usecases/get_product_events.dart';
import '../../domain/usecases/mark_product_as_consumed.dart';
import '../../domain/usecases/mark_product_as_discarded.dart';
import '../../domain/usecases/mark_product_as_opened.dart';
import 'product_detail_state.dart';

class ProductDetailCubit extends Cubit<ProductDetailState> {
  final GetProductById getProductById;
  final GetCategories getCategories;
  final DeleteProduct deleteProduct;
  final GetProductEvents? getProductEvents;
  final MarkProductAsOpened? markProductAsOpened;
  final MarkProductAsConsumed? markProductAsConsumed;
  final MarkProductAsDiscarded? markProductAsDiscarded;
  final DecreaseProductQuantity? decreaseProductQuantity;
  final ReminderService? reminderService;
  final SaveAsTemplate? saveAsTemplate;
  final AddToShoppingList? addToShoppingList;

  StreamSubscription<Product?>? _productSubscription;
  StreamSubscription<List<ProductEvent>>? _eventsSubscription;

  List<Category> _categories = const [];
  Product? _currentProduct;
  List<ProductEvent> _currentEvents = const [];
  String? _pendingActionMessage;

  ProductDetailCubit({
    required this.getProductById,
    required this.getCategories,
    required this.deleteProduct,
    this.getProductEvents,
    this.markProductAsOpened,
    this.markProductAsConsumed,
    this.markProductAsDiscarded,
    this.decreaseProductQuantity,
    this.reminderService,
    this.saveAsTemplate,
    this.addToShoppingList,
  }) : super(const ProductDetailLoading());

  Future<void> loadProduct(String productId) async {
    emit(const ProductDetailLoading());
    await _productSubscription?.cancel();
    await _eventsSubscription?.cancel();

    try {
      _categories = await getCategories();
    } catch (_) {
      _categories = const [];
    }

    if (getProductEvents != null) {
      _eventsSubscription = getProductEvents!.watch(productId).listen(
        (events) {
          _currentEvents = events;
          if (_currentProduct != null) {
            _emitLoaded(_currentProduct!);
          }
        },
        onError: (_) {},
      );
    }

    _productSubscription = getProductById.watch(productId).listen(
      (product) {
        _currentProduct = product;
        if (product == null) {
          emit(const ProductDetailNotFound());
        } else {
          _emitLoaded(product);
        }
      },
      onError: (error) {
        emit(ProductDetailError(error.toString()));
      },
    );
  }

  void _emitLoaded(Product product) {
    final category = _categories.cast<Category?>().firstWhere(
          (c) => c?.id == product.categoryId,
          orElse: () => null,
        );
    final message = _pendingActionMessage;
    _pendingActionMessage = null;
    emit(
      ProductDetailLoaded(
        product: product,
        category: category,
        events: _currentEvents,
        actionMessage: message,
      ),
    );
  }

  Future<void> markAsOpened({DateTime? openedDate}) async {
    final current = state;
    if (current is! ProductDetailLoaded || markProductAsOpened == null) return;
    try {
      _pendingActionMessage = 'Produk ditandai sedang digunakan (In Use)';
      final updated = await markProductAsOpened!(
        current.product,
        openedDate: openedDate,
      );
      _currentProduct = updated;
      _emitLoaded(updated);
    } catch (e) {
      _pendingActionMessage = null;
      emit(ProductDetailError(e.toString()));
    }
  }

  Future<void> markAsConsumed({
    String? note,
    bool alsoAddToShoppingList = false,
  }) async {
    final current = state;
    if (current is! ProductDetailLoaded || markProductAsConsumed == null) {
      return;
    }
    try {
      _pendingActionMessage = alsoAddToShoppingList
          ? 'Produk ditandai Habis dan ditambahkan ke Shopping List'
          : 'Produk ditandai telah habis (Consumed)';
      final updated = await markProductAsConsumed!(
        current.product,
        note: note,
      );
      if (alsoAddToShoppingList && addToShoppingList != null) {
        try {
          await addToShoppingList!.fromProduct(current.product);
        } catch (_) {}
      }
      _currentProduct = updated;
      _emitLoaded(updated);
    } catch (e) {
      _pendingActionMessage = null;
      emit(ProductDetailError(e.toString()));
    }
  }

  Future<void> markAsDiscarded({
    DiscardReason? reason,
    String? note,
    bool alsoAddToShoppingList = false,
  }) async {
    final current = state;
    if (current is! ProductDetailLoaded || markProductAsDiscarded == null) {
      return;
    }
    try {
      _pendingActionMessage = alsoAddToShoppingList
          ? 'Produk ditandai Dibuang dan ditambahkan ke Shopping List'
          : (reason != null
              ? 'Produk ditandai dibuang (${reason.displayName})'
              : 'Produk ditandai telah dibuang (Discarded)');
      final updated = await markProductAsDiscarded!(
        current.product,
        reason: reason,
        note: note,
      );
      if (alsoAddToShoppingList && addToShoppingList != null) {
        try {
          await addToShoppingList!.fromProduct(current.product);
        } catch (_) {}
      }
      _currentProduct = updated;
      _emitLoaded(updated);
    } catch (e) {
      _pendingActionMessage = null;
      emit(ProductDetailError(e.toString()));
    }
  }

  Future<void> addCurrentProductToShoppingList() async {
    final current = state;
    if (current is! ProductDetailLoaded || addToShoppingList == null) {
      return;
    }
    try {
      await addToShoppingList!.fromProduct(current.product);
      _pendingActionMessage =
          '"${current.product.name}" ditambahkan ke Shopping List.';
      _emitLoaded(current.product);
    } catch (e) {
      emit(ProductDetailError('Gagal menambah ke Shopping List: $e'));
    }
  }

  Future<Product?> decreaseQuantity(double usedAmount) async {
    final current = state;
    if (current is! ProductDetailLoaded || decreaseProductQuantity == null) {
      return null;
    }
    try {
      final updated = await decreaseProductQuantity!(
        current.product,
        usedAmount: usedAmount,
      );
      final unitLabel =
          (updated.unit != null && updated.unit!.trim().isNotEmpty)
              ? ' ${updated.unit!.trim()}'
              : '';
      final remText =
          DecreaseProductQuantity.formatQuantity(updated.quantity ?? 0);
      _pendingActionMessage = 'Jumlah diperbarui (sisa $remText$unitLabel)';
      _currentProduct = updated;
      _emitLoaded(updated);
      return updated;
    } catch (e) {
      _pendingActionMessage = null;
      emit(ProductDetailError(e.toString()));
      return null;
    }
  }

  Future<ProductTemplate?> saveCurrentProductAsTemplate({
    bool showFeedback = true,
  }) async {
    final current = state;
    if (current is! ProductDetailLoaded || saveAsTemplate == null) {
      return null;
    }
    try {
      final template = await saveAsTemplate!(current.product);
      if (showFeedback) {
        _pendingActionMessage =
            'Template "${template.name}" berhasil disimpan.';
        _emitLoaded(current.product);
      }
      return template;
    } catch (e) {
      emit(ProductDetailError('Gagal menyimpan template: $e'));
      return null;
    }
  }

  Future<void> deleteCurrentProduct(String productId) async {
    try {
      final currentState = state;
      final productName = currentState is ProductDetailLoaded
          ? currentState.product.name
          : 'Produk';
      unawaited(_productSubscription?.cancel());
      unawaited(_eventsSubscription?.cancel());
      if (reminderService != null) {
        try {
          await reminderService!.cancelRemindersForProduct(productId);
        } catch (_) {}
      }
      await deleteProduct(productId);
      emit(ProductDetailDeleted(productName));
    } catch (e) {
      emit(ProductDetailError('Gagal menghapus produk: $e'));
    }
  }

  @override
  Future<void> close() {
    unawaited(_productSubscription?.cancel());
    unawaited(_eventsSubscription?.cancel());
    return super.close();
  }
}
