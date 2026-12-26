import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../domain/entities/product_template.dart';
import '../../domain/usecases/delete_template.dart';
import '../../domain/usecases/get_templates.dart';
import 'template_list_state.dart';

class TemplateListCubit extends Cubit<TemplateListState> {
  final GetTemplates getTemplates;
  final DeleteTemplate deleteTemplate;
  final GetCategories? getCategories;

  StreamSubscription<List<ProductTemplate>>? _subscription;
  Map<String, Category> _categoriesMap = const {};

  TemplateListCubit({
    required this.getTemplates,
    required this.deleteTemplate,
    this.getCategories,
  }) : super(const TemplateListLoading());

  Future<void> loadTemplates() async {
    emit(const TemplateListLoading());
    unawaited(_subscription?.cancel());

    if (getCategories != null) {
      try {
        final list = await getCategories!();
        _categoriesMap = {for (final c in list) c.id: c};
      } catch (_) {
        _categoriesMap = const {};
      }
    }

    _subscription = getTemplates.watch().listen(
      (templates) {
        emit(
          TemplateListLoaded(
            templates: templates,
            categoriesMap: _categoriesMap,
          ),
        );
      },
      onError: (error) {
        emit(TemplateListError('Failed to load templates: $error'));
      },
    );
  }

  Future<void> removeTemplate(String id) async {
    try {
      await deleteTemplate(id);
    } catch (e) {
      emit(TemplateListError('Failed to delete template: $e'));
    }
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}

