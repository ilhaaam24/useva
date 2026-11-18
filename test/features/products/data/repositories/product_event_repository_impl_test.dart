import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/data/datasources/product_event_local_data_source.dart';
import 'package:useva/features/products/data/models/product_event_model.dart';
import 'package:useva/features/products/data/repositories/product_event_repository_impl.dart';
import 'package:useva/features/products/domain/entities/product_event.dart';

class MockProductEventLocalDataSource extends Mock
    implements ProductEventLocalDataSource {}

void main() {
  late MockProductEventLocalDataSource mockDataSource;
  late ProductEventRepositoryImpl repository;

  setUp(() {
    mockDataSource = MockProductEventLocalDataSource();
    repository = ProductEventRepositoryImpl(mockDataSource);
    registerFallbackValue(
      ProductEventModel(
        id: 'fallback',
        productId: 'fallback_prod',
        eventType: EventType.created,
        eventDate: DateTime.now(),
      ),
    );
  });

  final now = DateTime(2026, 11, 18);
  final testEvent = ProductEvent(
    id: 'evt_1',
    productId: 'prod_1',
    eventType: EventType.created,
    eventDate: now,
    note: 'Produk ditambahkan',
  );

  final testEventModel = ProductEventModel.fromEntity(testEvent);

  test('addEvent converts entity to model and inserts', () async {
    when(() => mockDataSource.insertEvent(any()))
        .thenAnswer((_) async {});

    await repository.addEvent(testEvent);

    verify(() => mockDataSource.insertEvent(any())).called(1);
  });

  test('getEventsForProduct delegates to localDataSource', () async {
    when(() => mockDataSource.getEventsForProduct('prod_1'))
        .thenAnswer((_) async => [testEventModel]);

    final result = await repository.getEventsForProduct('prod_1');

    expect(result, equals([testEventModel]));
    verify(() => mockDataSource.getEventsForProduct('prod_1')).called(1);
  });

  test('watchEventsForProduct delegates to localDataSource', () async {
    when(() => mockDataSource.watchEventsForProduct('prod_1'))
        .thenAnswer((_) => Stream.value([testEventModel]));

    final resultStream = repository.watchEventsForProduct('prod_1');

    expect(resultStream, emits([testEventModel]));
    verify(() => mockDataSource.watchEventsForProduct('prod_1')).called(1);
  });
}

