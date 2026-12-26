import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/enums.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/usecases/get_history_products.dart';
import 'history_state.dart';

class HistoryCubit extends Cubit<HistoryState> {
  final GetHistoryProducts getHistoryProducts;
  final GetCategories getCategories;

  StreamSubscription<List<Product>>? _subscription;
  List<Product> _allHistoryProducts = const [];
  Map<String, Category> _categoriesMap = const {};
  LifecycleStatus? _filterStatus;

  HistoryCubit({
    required this.getHistoryProducts,
    required this.getCategories,
  }) : super(const HistoryLoading());

  Future<void> loadHistory() async {
    emit(const HistoryLoading());
    await _subscription?.cancel();

    try {
      final categories = await getCategories();
      _categoriesMap = {for (final c in categories) c.id: c};
    } catch (_) {
      _categoriesMap = const {};
    }

    _subscription = getHistoryProducts.watch().listen(
      (products) {
        _allHistoryProducts = products;
        _emitComputedState();
      },
      onError: (error) {
        emit(HistoryError('Failed to load product history: $error'));
      },
    );
  }

  void setFilter(LifecycleStatus? status) {
    _filterStatus = status;
    if (_allHistoryProducts.isEmpty && state is HistoryEmpty) return;
    _emitComputedState();
  }

  void _emitComputedState() {
    if (_allHistoryProducts.isEmpty) {
      emit(const HistoryEmpty());
      return;
    }

    final filtered = _filterStatus == null
        ? _allHistoryProducts
        : _allHistoryProducts
            .where((p) => p.lifecycleStatus == _filterStatus)
            .toList();

    emit(
      HistoryLoaded(
        allHistoryProducts: _allHistoryProducts,
        filteredProducts: filtered,
        categoriesMap: _categoriesMap,
        filterStatus: _filterStatus,
      ),
    );
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
