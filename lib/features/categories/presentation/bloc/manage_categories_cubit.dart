import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/usecases/delete_category.dart';
import '../../domain/usecases/save_category.dart';
import 'manage_categories_state.dart';

class ManageCategoriesCubit extends Cubit<ManageCategoriesState> {
  final CategoryRepository categoryRepository;
  final SaveCategory saveCategory;
  final DeleteCategory deleteCategory;

  StreamSubscription<List<Category>>? _subscription;
  String? _pendingMessage;

  ManageCategoriesCubit({
    required this.categoryRepository,
    required this.saveCategory,
    required this.deleteCategory,
  }) : super(const ManageCategoriesLoading());

  Future<void> loadCategories() async {
    emit(const ManageCategoriesLoading());
    unawaited(_subscription?.cancel());

    _subscription = categoryRepository.watchCategories().listen(
      (categories) {
        final msg = _pendingMessage;
        _pendingMessage = null;
        emit(
          ManageCategoriesLoaded(
            categories: categories,
            feedbackMessage: msg,
          ),
        );
      },
      onError: (error) {
        emit(ManageCategoriesError('Gagal memuat kategori: $error'));
      },
    );
  }

  Future<void> addOrUpdateCategory({
    Category? existing,
    required String name,
    required String icon,
  }) async {
    try {
      _pendingMessage = existing != null
          ? 'Kategori "${name.trim()}" diperbarui.'
          : 'Kategori "${name.trim()}" ditambahkan.';
      await saveCategory(
        id: existing?.id,
        name: name,
        icon: icon,
        isDefault: existing?.isDefault ?? false,
        createdAt: existing?.createdAt,
      );
    } catch (e) {
      _pendingMessage = null;
      emit(ManageCategoriesError('Gagal menyimpan kategori: $e'));
    }
  }

  Future<void> removeCustomCategory(Category category) async {
    try {
      _pendingMessage =
          'Kategori "${category.name}" dihapus. Produk terkait dipindahkan ke Other.';
      await deleteCategory(category.id);
    } catch (e) {
      _pendingMessage = null;
      emit(ManageCategoriesError('Gagal menghapus kategori: $e'));
    }
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}

