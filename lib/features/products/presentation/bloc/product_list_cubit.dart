import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_active_products.dart';
import 'product_list_state.dart';

class ProductListCubit extends Cubit<ProductListState> {
  final GetActiveProducts getActiveProducts;
  StreamSubscription? _subscription;

  ProductListCubit({required this.getActiveProducts})
      : super(const ProductListInitial());

  void loadActiveProducts() {
    emit(const ProductListLoading());
    _subscription?.cancel();
    _subscription = getActiveProducts.watch().listen(
      (products) {
        if (products.isEmpty) {
          emit(const ProductListEmpty());
        } else {
          emit(ProductListLoaded(products));
        }
      },
      onError: (error) {
        emit(ProductListError(error.toString()));
      },
    );
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

