import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/entities/product_event.dart';
import 'package:useva/features/products/domain/repositories/product_event_repository.dart';
import 'package:useva/features/products/domain/repositories/product_repository.dart';
import 'package:useva/features/products/domain/services/lifecycle_transition_validator.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_consumed.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_discarded.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_opened.dart';

class MockProductRepository extends Mock implements ProductRepository {}
class MockProductEventRepository extends Mock
    implements ProductEventRepository {}

void main() {
  late MockProductRepository mockProductRepository;
  late MockProductEventRepository mockEventRepository;
  late MarkProductAsOpened markAsOpened;
  late MarkProductAsConsumed markAsConsumed;
  late MarkProductAsDiscarded markAsDiscarded;

  setUpAll(() {
    registerFallbackValue(
      Product(
        id: 'fallback',
        name: 'fallback',
        categoryId: 'cat_other',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    registerFallbackValue(
      ProductEvent(
        id: 'evt_fallback',
        productId: 'fallback',
        eventType: EventType.created,
        eventDate: DateTime(2026),
      ),
    );
  });

  setUp(() {
    mockProductRepository = MockProductRepository();
    mockEventRepository = MockProductEventRepository();
    markAsOpened = MarkProductAsOpened(
      productRepository: mockProductRepository,
      productEventRepository: mockEventRepository,
    );
    markAsConsumed = MarkProductAsConsumed(
      productRepository: mockProductRepository,
      productEventRepository: mockEventRepository,
    );
    markAsDiscarded = MarkProductAsDiscarded(
      productRepository: mockProductRepository,
      productEventRepository: mockEventRepository,
    );
  });

  Product makeProduct(LifecycleStatus status, {int? paoValue}) {
    return Product(
      id: 'prod_1',
      name: 'Serum Vitamin C',
      categoryId: 'cat_skincare_beauty',
      paoValue: paoValue,
      paoUnit: paoValue != null ? PaoUnit.month : null,
      lifecycleStatus: status,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
  }

  group('LifecycleTransitionValidator (Tasks 6.2 & 6.3)', () {
    test('allows valid transitions: stored->inUse/consumed/discarded, inUse->consumed/discarded', () {
      expect(
        LifecycleTransitionValidator.canTransition(
          LifecycleStatus.stored,
          LifecycleStatus.inUse,
        ),
        isTrue,
      );
      expect(
        LifecycleTransitionValidator.canTransition(
          LifecycleStatus.stored,
          LifecycleStatus.consumed,
        ),
        isTrue,
      );
      expect(
        LifecycleTransitionValidator.canTransition(
          LifecycleStatus.stored,
          LifecycleStatus.discarded,
        ),
        isTrue,
      );
      expect(
        LifecycleTransitionValidator.canTransition(
          LifecycleStatus.inUse,
          LifecycleStatus.consumed,
        ),
        isTrue,
      );
      expect(
        LifecycleTransitionValidator.canTransition(
          LifecycleStatus.inUse,
          LifecycleStatus.discarded,
        ),
        isTrue,
      );
    });

    test('rejects invalid transitions: consumed->stored, discarded->inUse, inUse->stored, etc.', () {
      final invalidPairs = [
        (LifecycleStatus.stored, LifecycleStatus.stored),
        (LifecycleStatus.inUse, LifecycleStatus.stored),
        (LifecycleStatus.inUse, LifecycleStatus.inUse),
        (LifecycleStatus.consumed, LifecycleStatus.stored),
        (LifecycleStatus.consumed, LifecycleStatus.inUse),
        (LifecycleStatus.consumed, LifecycleStatus.consumed),
        (LifecycleStatus.consumed, LifecycleStatus.discarded),
        (LifecycleStatus.discarded, LifecycleStatus.stored),
        (LifecycleStatus.discarded, LifecycleStatus.inUse),
        (LifecycleStatus.discarded, LifecycleStatus.consumed),
        (LifecycleStatus.discarded, LifecycleStatus.discarded),
      ];

      for (final pair in invalidPairs) {
        expect(
          LifecycleTransitionValidator.canTransition(pair.$1, pair.$2),
          isFalse,
          reason: '${pair.$1} -> ${pair.$2} should be invalid',
        );
        expect(
          () => LifecycleTransitionValidator.validate(pair.$1, pair.$2),
          throwsA(isA<InvalidLifecycleTransitionException>()),
        );
      }
    });
  });

  group('MarkProductAsOpened (Tasks 6.1 & 6.4)', () {
    test('transitions stored -> inUse, sets openedDate, records opened event with PAO info', () async {
      final stored = makeProduct(LifecycleStatus.stored, paoValue: 6);
      final customOpened = DateTime(2026, 1, 31);

      when(() => mockProductRepository.updateProduct(any()))
          .thenAnswer((_) async {});
      when(() => mockEventRepository.addEvent(any())).thenAnswer((_) async {});

      final updated = await markAsOpened(stored, openedDate: customOpened);

      expect(updated.lifecycleStatus, LifecycleStatus.inUse);
      expect(updated.openedDate, DateTime(2026, 1, 31));
      verify(() => mockProductRepository.updateProduct(updated)).called(1);
      verify(
        () => mockEventRepository.addEvent(
          any(
            that: isA<ProductEvent>()
                .having((e) => e.eventType, 'eventType', EventType.opened)
                .having((e) => e.note, 'note', contains('31/07/2026')),
          ),
        ),
      ).called(1);
    });

    test('throws InvalidLifecycleTransitionException if already inUse or consumed', () async {
      final inUse = makeProduct(LifecycleStatus.inUse);
      final consumed = makeProduct(LifecycleStatus.consumed);

      expect(
        () => markAsOpened(inUse),
        throwsA(isA<InvalidLifecycleTransitionException>()),
      );
      expect(
        () => markAsOpened(consumed),
        throwsA(isA<InvalidLifecycleTransitionException>()),
      );
      verifyNever(() => mockProductRepository.updateProduct(any()));
      verifyNever(() => mockEventRepository.addEvent(any()));
    });
  });

  group('MarkProductAsConsumed (Tasks 6.1 & 6.5)', () {
    test('transitions inUse -> consumed, sets consumedAt, records consumed event', () async {
      final inUse = makeProduct(LifecycleStatus.inUse);
      final now = DateTime(2026, 11, 20, 10, 0);

      when(() => mockProductRepository.updateProduct(any()))
          .thenAnswer((_) async {});
      when(() => mockEventRepository.addEvent(any())).thenAnswer((_) async {});

      final updated = await markAsConsumed(inUse, consumedAt: now);

      expect(updated.lifecycleStatus, LifecycleStatus.consumed);
      expect(updated.consumedAt, now);
      verify(() => mockProductRepository.updateProduct(updated)).called(1);
      verify(
        () => mockEventRepository.addEvent(
          any(
            that: isA<ProductEvent>()
                .having((e) => e.eventType, 'eventType', EventType.consumed),
          ),
        ),
      ).called(1);
    });

    test('allows stored -> consumed directly and rejects discarded -> consumed', () async {
      final stored = makeProduct(LifecycleStatus.stored);
      final discarded = makeProduct(LifecycleStatus.discarded);

      when(() => mockProductRepository.updateProduct(any()))
          .thenAnswer((_) async {});
      when(() => mockEventRepository.addEvent(any())).thenAnswer((_) async {});

      final updated = await markAsConsumed(stored);
      expect(updated.lifecycleStatus, LifecycleStatus.consumed);

      expect(
        () => markAsConsumed(discarded),
        throwsA(isA<InvalidLifecycleTransitionException>()),
      );
    });
  });

  group('MarkProductAsDiscarded (Tasks 6.1 & 6.6)', () {
    test('transitions stored -> discarded, sets discardedAt, records discarded event', () async {
      final stored = makeProduct(LifecycleStatus.stored);
      final now = DateTime(2026, 11, 20, 12, 0);

      when(() => mockProductRepository.updateProduct(any()))
          .thenAnswer((_) async {});
      when(() => mockEventRepository.addEvent(any())).thenAnswer((_) async {});

      final updated = await markAsDiscarded(stored, discardedAt: now);

      expect(updated.lifecycleStatus, LifecycleStatus.discarded);
      expect(updated.discardedAt, now);
      verify(() => mockProductRepository.updateProduct(updated)).called(1);
      verify(
        () => mockEventRepository.addEvent(
          any(
            that: isA<ProductEvent>()
                .having((e) => e.eventType, 'eventType', EventType.discarded),
          ),
        ),
      ).called(1);
    });

    test('rejects consumed -> discarded', () async {
      final consumed = makeProduct(LifecycleStatus.consumed);

      expect(
        () => markAsDiscarded(consumed),
        throwsA(isA<InvalidLifecycleTransitionException>()),
      );
      verifyNever(() => mockProductRepository.updateProduct(any()));
      verifyNever(() => mockEventRepository.addEvent(any()));
    });
  });
}

