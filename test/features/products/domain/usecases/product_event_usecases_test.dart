import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product_event.dart';
import 'package:useva/features/products/domain/repositories/product_event_repository.dart';
import 'package:useva/features/products/domain/usecases/add_product_event.dart';
import 'package:useva/features/products/domain/usecases/get_product_events.dart';

class MockProductEventRepository extends Mock
    implements ProductEventRepository {}

void main() {
  late MockProductEventRepository mockRepository;
  late AddProductEvent addProductEvent;
  late GetProductEvents getProductEvents;

  setUp(() {
    mockRepository = MockProductEventRepository();
    addProductEvent = AddProductEvent(mockRepository);
    getProductEvents = GetProductEvents(mockRepository);
  });

  final now = DateTime(2026, 11, 18);
  final testEvent = ProductEvent(
    id: 'evt_10',
    productId: 'prod_10',
    eventType: EventType.created,
    eventDate: now,
  );

  test('AddProductEvent calls repository.addEvent', () async {
    when(() => mockRepository.addEvent(testEvent)).thenAnswer((_) async {});

    await addProductEvent(testEvent);

    verify(() => mockRepository.addEvent(testEvent)).called(1);
  });

  test('GetProductEvents calls repository.getEventsForProduct', () async {
    when(() => mockRepository.getEventsForProduct('prod_10'))
        .thenAnswer((_) async => [testEvent]);

    final result = await getProductEvents('prod_10');

    expect(result, equals([testEvent]));
    verify(() => mockRepository.getEventsForProduct('prod_10')).called(1);
  });

  test('GetProductEvents.watch calls repository.watchEventsForProduct', () async {
    when(() => mockRepository.watchEventsForProduct('prod_10'))
        .thenAnswer((_) => Stream.value([testEvent]));

    final resultStream = getProductEvents.watch('prod_10');

    expect(resultStream, emits([testEvent]));
    verify(() => mockRepository.watchEventsForProduct('prod_10')).called(1);
  });
}

