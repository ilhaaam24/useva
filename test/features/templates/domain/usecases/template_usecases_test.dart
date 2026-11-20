import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/templates/data/datasources/product_template_local_data_source.dart';
import 'package:useva/features/templates/data/repositories/product_template_repository_impl.dart';
import 'package:useva/features/templates/domain/usecases/create_product_from_template.dart';
import 'package:useva/features/templates/domain/usecases/delete_template.dart';
import 'package:useva/features/templates/domain/usecases/get_templates.dart';
import 'package:useva/features/templates/domain/usecases/save_as_template.dart';

void main() {
  late AppDatabase db;
  late ProductTemplateRepositoryImpl repository;
  late SaveAsTemplate saveAsTemplate;
  late GetTemplates getTemplates;
  late DeleteTemplate deleteTemplate;
  late CreateProductFromTemplate createProductFromTemplate;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    final dataSource = ProductTemplateLocalDataSourceImpl(db);
    repository = ProductTemplateRepositoryImpl(dataSource);
    saveAsTemplate = SaveAsTemplate(repository);
    getTemplates = GetTemplates(repository);
    deleteTemplate = DeleteTemplate(repository);
    createProductFromTemplate = CreateProductFromTemplate();
  });

  tearDown(() async {
    await db.close();
  });

  final sampleProduct = Product(
    id: 'prod_1',
    name: 'Hydrating Toner',
    brand: 'Pyunkang Yul',
    categoryId: 'cat_skincare_beauty',
    imagePath: '/mock/toner.jpg',
    quantity: 1,
    unit: 'ml',
    storageLocation: 'Meja Rias',
    purchaseDate: DateTime(2026, 1, 10),
    expiryDate: DateTime(2027, 6, 1),
    openedDate: DateTime(2026, 2, 1),
    paoValue: 12,
    paoUnit: PaoUnit.month,
    lifecycleStatus: LifecycleStatus.inUse,
    purchasePrice: 145000,
    createdAt: DateTime(2026, 1, 10),
    updatedAt: DateTime(2026, 2, 1),
  );

  test('SaveAsTemplate persists non-date fields and updates matching template without duplicating',
      () async {
    final saved1 = await saveAsTemplate(sampleProduct);

    expect(saved1.name, equals('Hydrating Toner'));
    expect(saved1.brand, equals('Pyunkang Yul'));
    expect(saved1.categoryId, equals('cat_skincare_beauty'));
    expect(saved1.imagePath, equals('/mock/toner.jpg'));
    expect(saved1.unit, equals('ml'));
    expect(saved1.storageLocation, equals('Meja Rias'));
    expect(saved1.paoValue, equals(12));
    expect(saved1.paoUnit, equals(PaoUnit.month));

    // Saving again with updated storageLocation updates in-place instead of duplicating
    final updatedProduct = sampleProduct.copyWith(
      id: 'prod_2',
      storageLocation: 'Kamar Mandi',
    );
    final saved2 = await saveAsTemplate(updatedProduct);

    final all = await getTemplates();
    expect(all.length, equals(1));
    expect(saved2.id, equals(saved1.id));
    expect(all.first.storageLocation, equals('Kamar Mandi'));
  });

  test('DeleteTemplate removes template from database', () async {
    final saved = await saveAsTemplate(sampleProduct);
    expect((await getTemplates()).length, equals(1));

    await deleteTemplate(saved.id);
    expect(await getTemplates(), isEmpty);
  });

  test('CreateProductFromTemplate pre-fills template fields and leaves instance dates null by default',
      () async {
    final template = await saveAsTemplate(sampleProduct);

    final draft = createProductFromTemplate(template);
    expect(draft.id, isNot(equals(sampleProduct.id)));
    expect(draft.name, equals('Hydrating Toner'));
    expect(draft.brand, equals('Pyunkang Yul'));
    expect(draft.categoryId, equals('cat_skincare_beauty'));
    expect(draft.imagePath, equals('/mock/toner.jpg'));
    expect(draft.unit, equals('ml'));
    expect(draft.storageLocation, equals('Meja Rias'));
    expect(draft.paoValue, equals(12));
    expect(draft.paoUnit, equals(PaoUnit.month));

    // Dates MUST be empty so user confirms/fills them fresh
    expect(draft.purchaseDate, isNull);
    expect(draft.expiryDate, isNull);
    expect(draft.openedDate, isNull);
    expect(draft.lifecycleStatus, equals(LifecycleStatus.stored));

    // Providing openedDate sets status to inUse
    final openedDraft = createProductFromTemplate(
      template,
      expiryDate: DateTime(2028, 1, 1),
      openedDate: DateTime(2026, 11, 20),
    );
    expect(openedDraft.expiryDate, equals(DateTime(2028, 1, 1)));
    expect(openedDraft.openedDate, equals(DateTime(2026, 11, 20)));
    expect(openedDraft.lifecycleStatus, equals(LifecycleStatus.inUse));
  });
}

