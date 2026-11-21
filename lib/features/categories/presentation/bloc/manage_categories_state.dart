import 'package:equatable/equatable.dart';
import '../../domain/entities/category.dart';

abstract class ManageCategoriesState extends Equatable {
  const ManageCategoriesState();

  @override
  List<Object?> get props => [];
}

class ManageCategoriesLoading extends ManageCategoriesState {
  const ManageCategoriesLoading();
}

class ManageCategoriesLoaded extends ManageCategoriesState {
  final List<Category> categories;
  final String? feedbackMessage;

  const ManageCategoriesLoaded({
    required this.categories,
    this.feedbackMessage,
  });

  @override
  List<Object?> get props => [categories, feedbackMessage];
}

class ManageCategoriesError extends ManageCategoriesState {
  final String message;

  const ManageCategoriesError(this.message);

  @override
  List<Object?> get props => [message];
}

