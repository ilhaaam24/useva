enum LifecycleStatus {
  stored,
  inUse,
  consumed,
  discarded;

  String get displayName {
    switch (this) {
      case LifecycleStatus.stored:
        return 'Stored';
      case LifecycleStatus.inUse:
        return 'In Use';
      case LifecycleStatus.consumed:
        return 'Consumed';
      case LifecycleStatus.discarded:
        return 'Discarded';
    }
  }

  bool get isActive =>
      this == LifecycleStatus.stored || this == LifecycleStatus.inUse;
}

enum PaoUnit {
  month,
  year;

  String get displayName {
    switch (this) {
      case PaoUnit.month:
        return 'Months (M)';
      case PaoUnit.year:
        return 'Years (Y)';
    }
  }

  String get shortLabel {
    switch (this) {
      case PaoUnit.month:
        return 'M';
      case PaoUnit.year:
        return 'Y';
    }
  }
}

enum EventType {
  created,
  opened,
  updated,
  consumed,
  discarded;

  String get displayName {
    switch (this) {
      case EventType.created:
        return 'Created';
      case EventType.opened:
        return 'Opened';
      case EventType.updated:
        return 'Updated';
      case EventType.consumed:
        return 'Consumed';
      case EventType.discarded:
        return 'Discarded';
    }
  }
}

enum ReminderDateType {
  expiry,
  pao;

  String get displayName {
    switch (this) {
      case ReminderDateType.expiry:
        return 'EXP';
      case ReminderDateType.pao:
        return 'PAO';
    }
  }
}

enum ProductDateStatus {
  expired,
  expiringToday,
  expiringSoon,
  paoEnded,
  paoEndingToday,
  paoEndingSoon,
  ok;

  bool get isOverdue =>
      this == ProductDateStatus.expired || this == ProductDateStatus.paoEnded;

  bool get isToday =>
      this == ProductDateStatus.expiringToday ||
      this == ProductDateStatus.paoEndingToday;

  bool get isUrgent => isOverdue || isToday;

  bool get isSoon =>
      this == ProductDateStatus.expiringSoon ||
      this == ProductDateStatus.paoEndingSoon;

  bool get needsAttention => this != ProductDateStatus.ok;

  String get badgeLabel {
    switch (this) {
      case ProductDateStatus.expired:
        return 'Expired';
      case ProductDateStatus.expiringToday:
        return 'EXP Today';
      case ProductDateStatus.expiringSoon:
        return 'Expiring Soon';
      case ProductDateStatus.paoEnded:
        return 'PAO Ended';
      case ProductDateStatus.paoEndingToday:
        return 'PAO Today';
      case ProductDateStatus.paoEndingSoon:
        return 'PAO Ending';
      case ProductDateStatus.ok:
        return 'Active';
    }
  }
}

enum ProductSortOption {
  newest,
  relevantDateAsc,
  nameAsc,
  nameDesc;

  String get displayName {
    switch (this) {
      case ProductSortOption.newest:
        return 'Recently Added';
      case ProductSortOption.relevantDateAsc:
        return 'Soonest EXP / PAO';
      case ProductSortOption.nameAsc:
        return 'Name (A-Z)';
      case ProductSortOption.nameDesc:
        return 'Name (Z-A)';
    }
  }
}

enum ProductLifecycleFilter {
  allActive,
  stored,
  inUse;

  String get displayName {
    switch (this) {
      case ProductLifecycleFilter.allActive:
        return 'All Active';
      case ProductLifecycleFilter.stored:
        return 'Stored';
      case ProductLifecycleFilter.inUse:
        return 'In Use';
    }
  }
}

enum DiscardReason {
  expired,
  disliked,
  damaged,
  other;

  String get displayName {
    switch (this) {
      case DiscardReason.expired:
        return 'Expired';
      case DiscardReason.disliked:
        return 'Disliked';
      case DiscardReason.damaged:
        return 'Damaged';
      case DiscardReason.other:
        return 'Other';
    }
  }
}

enum AppThemeMode {
  system,
  light,
  dark;

  String get displayName {
    switch (this) {
      case AppThemeMode.system:
        return 'System';
      case AppThemeMode.light:
        return 'Light';
      case AppThemeMode.dark:
        return 'Dark';
    }
  }
}

