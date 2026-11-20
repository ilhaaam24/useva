import 'package:uuid/uuid.dart';
import '../../../products/domain/entities/product.dart';
import '../entities/product_template.dart';
import '../repositories/product_template_repository.dart';

class SaveAsTemplate {
  final ProductTemplateRepository repository;
  final Uuid uuid;

  SaveAsTemplate(this.repository, {Uuid? uuid}) : uuid = uuid ?? const Uuid();

  /// Saves reusable non-date attributes from [product] as a [ProductTemplate].
  /// If a template with the same name, brand, and category already exists,
  /// it is updated in place to avoid duplicate templates.
  Future<ProductTemplate> call(Product product) async {
    final now = DateTime.now();
    final existingTemplates = await repository.getTemplates();

    final normalizedName = product.name.trim().toLowerCase();
    final normalizedBrand = (product.brand ?? '').trim().toLowerCase();

    ProductTemplate? existing;
    for (final t in existingTemplates) {
      if (t.name.trim().toLowerCase() == normalizedName &&
          (t.brand ?? '').trim().toLowerCase() == normalizedBrand &&
          t.categoryId == product.categoryId) {
        existing = t;
        break;
      }
    }

    final template = ProductTemplate(
      id: existing?.id ?? uuid.v4(),
      name: product.name.trim(),
      brand: product.brand?.trim().isEmpty == true ? null : product.brand?.trim(),
      categoryId: product.categoryId,
      imagePath: product.imagePath,
      unit: product.unit?.trim().isEmpty == true ? null : product.unit?.trim(),
      storageLocation: product.storageLocation?.trim().isEmpty == true
          ? null
          : product.storageLocation?.trim(),
      paoValue: product.paoValue,
      paoUnit: product.paoValue != null ? product.paoUnit : null,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await repository.saveTemplate(template);
    return template;
  }
}

