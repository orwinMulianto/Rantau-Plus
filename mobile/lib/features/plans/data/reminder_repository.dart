/// Kontrak frontend. Adapter HTTP dibuat setelah kontrak backend disepakati.
class LifeReminder {
  const LifeReminder({
    required this.id,
    required this.title,
    required this.category,
    required this.dueAt,
    required this.leadMinutes,
    this.completed = false,
  });
  final String id, title, category;
  final DateTime dueAt;
  final int leadMinutes;
  final bool completed;
}

class ReminderDraft {
  const ReminderDraft({
    required this.title,
    required this.category,
    required this.dueAt,
    required this.leadMinutes,
  });
  final String title, category;
  final DateTime dueAt;
  final int leadMinutes;
}

abstract interface class ReminderRepository {
  bool get available;
  Future<List<LifeReminder>> load();
  Future<LifeReminder> create(ReminderDraft draft);
  Future<void> complete(String id);
  Future<void> delete(String id);
}

class ReminderUnavailable implements Exception {
  const ReminderUnavailable();
  static const message = 'Pengingat belum tersedia untuk disimpan saat ini.';
}

/// Tidak menyimpan data palsu dan tidak memanggil endpoint yang belum ada.
class UnavailableReminderRepository implements ReminderRepository {
  const UnavailableReminderRepository();
  @override
  bool get available => false;
  @override
  Future<List<LifeReminder>> load() async => throw const ReminderUnavailable();
  @override
  Future<LifeReminder> create(ReminderDraft draft) async =>
      throw const ReminderUnavailable();
  @override
  Future<void> complete(String id) async => throw const ReminderUnavailable();
  @override
  Future<void> delete(String id) async => throw const ReminderUnavailable();
}
