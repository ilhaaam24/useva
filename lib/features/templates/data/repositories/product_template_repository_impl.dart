import '../../domain/entities/product_template.dart';
import '../../domain/repositories/product_template_repository.dart';
import '../datasources/product_template_local_data_source.dart';
import '../models/product_template_model.dart';

class ProductTemplateRepositoryImpl implements ProductTemplateRepository {
  final ProductTemplateLocalDataSource localDataSource;

  ProductTemplateRepositoryImpl(this.localDataSource);

  @override
  Future<List<ProductTemplate>> getTemplates() {
    return localDataSource.getAllTemplates();
  }

  @override
  Stream<List<ProductTemplate>> watchTemplates() {
    return localDataSource.watchAllTemplates();
  }

  @override
  Future<ProductTemplate?> getTemplateById(String id) {
    return localDataSource.getTemplateById(id);
  }

  @override
  Future<void> saveTemplate(ProductTemplate template) {
    return localDataSource
        .upsertTemplate(ProductTemplateModel.fromEntity(template));
  }

  @override
  Future<void> deleteTemplate(String id) {
    return localDataSource.deleteTemplate(id);
  }
}

