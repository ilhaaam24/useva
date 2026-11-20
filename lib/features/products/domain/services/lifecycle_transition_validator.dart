import '../../../../core/constants/enums.dart';

class InvalidLifecycleTransitionException implements Exception {
  final LifecycleStatus from;
  final LifecycleStatus to;
  final String message;

  const InvalidLifecycleTransitionException({
    required this.from,
    required this.to,
    required this.message,
  });

  @override
  String toString() => message;
}

class LifecycleTransitionValidator {
  const LifecycleTransitionValidator._();

  /// Allowed lifecycle transitions (Sprint 6 Tasks 6.2 & 6.3):
  /// - stored -> inUse
  /// - stored -> consumed
  /// - stored -> discarded
  /// - inUse -> consumed
  /// - inUse -> discarded
  /// All other transitions (including any transition out of consumed/discarded
  /// or backwards to stored) are invalid.
  static bool canTransition(LifecycleStatus from, LifecycleStatus to) {
    switch (from) {
      case LifecycleStatus.stored:
        return to == LifecycleStatus.inUse ||
            to == LifecycleStatus.consumed ||
            to == LifecycleStatus.discarded;
      case LifecycleStatus.inUse:
        return to == LifecycleStatus.consumed ||
            to == LifecycleStatus.discarded;
      case LifecycleStatus.consumed:
      case LifecycleStatus.discarded:
        return false;
    }
  }

  static void validate(LifecycleStatus from, LifecycleStatus to) {
    if (!canTransition(from, to)) {
      throw InvalidLifecycleTransitionException(
        from: from,
        to: to,
        message:
            'Transisi status tidak valid: tidak dapat mengubah status dari ${from.displayName} ke ${to.displayName}.',
      );
    }
  }
}

