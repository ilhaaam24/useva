import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../products/domain/entities/product.dart';

abstract class HistoryState extends Equatable {
  const HistoryState();

  @override
  List<Object?> get props => [];
}

class HistoryLoading extends HistoryState {
  const HistoryLoading();
}

class HistoryEmpty extends HistoryState {
  const HistoryEmpty();
}

class HistoryLoaded extends HistoryState {
  final List<Product> allHistoryProducts;
  final List<Product> filteredProducts;
  final Map<String, Category> categoriesMap;
  final LifecycleStatus? filterStatus; // null = All, consumed, or discarded

  const HistoryLoaded({
    required this.allHistoryProducts,
    required this.filteredProducts,
    required this.categoriesMap,
    this.filterStatus,
  });

  int get consumedCount => allHistoryProducts
      .where((p) => p.lifecycleStatus == LifecycleStatus.consumed)
      .length;

  int get discardedCount => allHistoryProducts
      .where((p) => p.lifecycleStatus == LifecycleStatus.discarded)
      .length;

  @override
  List<Object?> get props => [
        allHistoryProducts,
        filteredProducts,
        categoriesMap,
        filterStatus,
      ];
}

class HistoryError extends HistoryState {
  final String message;

  const HistoryError(this.message);

  @override
  List<Object?> get props => [message];
}

