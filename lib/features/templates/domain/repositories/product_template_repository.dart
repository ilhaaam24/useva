import '../entities/product_template.dart';

abstract class ProductTemplateRepository {
  Future<List<ProductTemplate>> getTemplates();
  Stream<List<ProductTemplate>> watchTemplates();
  Future<ProductTemplate?> getTemplateById(String id);
  Future<void> saveTemplate(ProductTemplate template);
  Future<void> deleteTemplate(String id);
}

