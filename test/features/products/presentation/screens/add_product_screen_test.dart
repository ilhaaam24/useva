import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/core/services/image_service.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/usecases/add_product.dart';
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/screens/add_product_screen.dart';

class MockGetCategories extends Mock implements GetCategories {}
class MockAddProduct extends Mock implements AddProduct {}

void main() {
  late MockGetCategories mockGetCategories;
  late MockAddProduct mockAddProduct;

  setUp(() {
    mockGetCategories = MockGetCategories();
    mockAddProduct = MockAddProduct();

    if (sl.isRegistered<GetCategories>()) {
      sl.unregister<GetCategories>();
    }
    sl.registerLazySingleton<GetCategories>(() => mockGetCategories);

    if (sl.isRegistered<AddProductCubit>()) {
      sl.unregister<AddProductCubit>();
    }
    sl.registerFactory(() => AddProductCubit(addProduct: mockAddProduct));

    if (!sl.isRegistered<ImageService>()) {
      sl.registerLazySingleton<ImageService>(() => ImageService());
    }
  });

  tearDown(() {
    if (sl.isRegistered<GetCategories>()) {
      sl.unregister<GetCategories>();
    }
    if (sl.isRegistered<AddProductCubit>()) {
      sl.unregister<AddProductCubit>();
    }
  });

  testWidgets('AddProductScreen renders form fields and validates empty name',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    when(() => mockGetCategories()).thenAnswer(
      (_) async => [
        Category(
          id: 'cat_1',
          name: 'Food & Beverage',
          createdAt: DateTime.now(),
        ),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: AddProductScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify title and main fields
    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Product Photo'), findsOneWidget);
    expect(find.text('Product Name *'), findsOneWidget);
    expect(find.text('Category *'), findsOneWidget);
    expect(find.text('Brand'), findsOneWidget);
    expect(find.text('Purchase Date'), findsOneWidget);
    expect(find.text('Expiry Date (EXP)'), findsOneWidget);
    expect(find.text('Date Opened'), findsOneWidget);
    expect(find.text('PAO Duration'), findsOneWidget);
    expect(find.text('Save Product'), findsOneWidget);

    // Tap submit button without filling name
    await tester.tap(find.text('Save Product'));
    await tester.pumpAndSettle();

    // Verify validation error
    expect(find.text('Product name is required'), findsOneWidget);

    // Verify PAO info button opens explanation dialog
    expect(find.byKey(const Key('pao_info_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pao_info_button')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('PAO (Period After Opening) is how long a product stays usable'),
      findsOneWidget,
    );
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
  });
}
