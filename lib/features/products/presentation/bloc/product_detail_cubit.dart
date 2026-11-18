import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../domain/usecases/delete_product.dart';
import '../../domain/usecases/get_product_by_id.dart';
import 'product_detail_state.dart';

class ProductDetailCubit extends Cubit<ProductDetailState> {
  final GetProductById getProductById;
  final GetCategories getCategories;
  final DeleteProduct deleteProduct;
  StreamSubscription? _subscription;

  ProductDetailCubit({
    required this.getProductById,
    required this.getCategories,
    required this.deleteProduct,
  }) : super(const ProductDetailLoading());

  void loadProduct(String productId) async {
    emit(const ProductDetailLoading());
    _subscription?.cancel();

    List<Category> categories = [];
    try {
      categories = await getCategories();
    } catch (_) {}

    _subscription = getProductById.watch(productId).listen(
      (product) {
        if (product == null) {
          emit(const ProductDetailNotFound());
        } else {
          final category = categories.cast<Category?>().firstWhere(
                (c) => c?.id == product.categoryId,
                orElse: () => null,
              );
          emit(ProductDetailLoaded(product: product, category: category));
        }
      },
      onError: (error) {
        emit(ProductDetailError(error.toString()));
      },
    );
  }

  Future<void> deleteCurrentProduct(String productId) async {
    try {
      final currentState = state;
      final productName = currentState is ProductDetailLoaded
          ? currentState.product.name
          : 'Produk';
      _subscription?.cancel();
      await deleteProduct(productId);
      emit(ProductDetailDeleted(productName));
    } catch (e) {
      emit(ProductDetailError('Gagal menghapus produk: $e'));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
