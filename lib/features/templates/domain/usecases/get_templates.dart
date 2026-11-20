import '../entities/product_template.dart';
import '../repositories/product_template_repository.dart';

class GetTemplates {
  final ProductTemplateRepository repository;

  GetTemplates(this.repository);

  Future<List<ProductTemplate>> call() {
    return repository.getTemplates();
  }

  Stream<List<ProductTemplate>> watch() {
    return repository.watchTemplates();
  }
}

