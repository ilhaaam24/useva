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

