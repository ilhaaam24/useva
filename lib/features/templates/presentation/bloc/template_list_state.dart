import 'package:equatable/equatable.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/product_template.dart';

abstract class TemplateListState extends Equatable {
  const TemplateListState();

  @override
  List<Object?> get props => [];
}

class TemplateListLoading extends TemplateListState {
  const TemplateListLoading();
}

class TemplateListLoaded extends TemplateListState {
  final List<ProductTemplate> templates;
  final Map<String, Category> categoriesMap;

  const TemplateListLoaded({
    required this.templates,
    this.categoriesMap = const {},
  });

  @override
  List<Object?> get props => [templates, categoriesMap];
}

class TemplateListError extends TemplateListState {
  final String message;

  const TemplateListError(this.message);

  @override
  List<Object?> get props => [message];
}

