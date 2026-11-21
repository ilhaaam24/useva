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
        return 'Bulan (M)';
      case PaoUnit.year:
        return 'Tahun (Y)';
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
        return 'Dibuat';
      case EventType.opened:
        return 'Dibuka';
      case EventType.updated:
        return 'Diperbarui';
      case EventType.consumed:
        return 'Habis';
      case EventType.discarded:
        return 'Dibuang';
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
        return 'EXP Hari Ini';
      case ProductDateStatus.expiringSoon:
        return 'Expiring Soon';
      case ProductDateStatus.paoEnded:
        return 'PAO Berakhir';
      case ProductDateStatus.paoEndingToday:
        return 'PAO Hari Ini';
      case ProductDateStatus.paoEndingSoon:
        return 'PAO Ending';
      case ProductDateStatus.ok:
        return 'Aktif';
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
        return 'Terbaru Ditambahkan';
      case ProductSortOption.relevantDateAsc:
        return 'Tanggal EXP/PAO Terdekat';
      case ProductSortOption.nameAsc:
        return 'Nama (A-Z)';
      case ProductSortOption.nameDesc:
        return 'Nama (Z-A)';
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
        return 'Semua Aktif';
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
        return 'Kedaluwarsa';
      case DiscardReason.disliked:
        return 'Tidak Suka';
      case DiscardReason.damaged:
        return 'Rusak';
      case DiscardReason.other:
        return 'Lainnya';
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
        return 'Sistem';
      case AppThemeMode.light:
        return 'Terang';
      case AppThemeMode.dark:
        return 'Gelap';
    }
  }
}

