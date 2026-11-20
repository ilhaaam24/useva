import '../repositories/product_template_repository.dart';

class DeleteTemplate {
  final ProductTemplateRepository repository;

  DeleteTemplate(this.repository);

  Future<void> call(String id) {
    return repository.deleteTemplate(id);
  }
}

