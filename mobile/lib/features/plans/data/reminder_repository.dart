import 'dart:math';

/// Kontrak frontend untuk pengingat; adapter HTTP ada di
/// `http_reminder_repository.dart`.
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
    required this.idempotencyKey,
  });
  final String title, category;
  final DateTime dueAt;
  final int leadMinutes;

  /// Sama untuk percobaan ulang draft yang sama agar server tidak mencatat
  /// pengingat ganda; buat baru dengan [newIdempotencyKey] saat isi berubah.
  final String idempotencyKey;
}

final _secureRandom = Random.secure();

/// UUID v4 acak untuk header `Idempotency-Key`.
String newIdempotencyKey() {
  final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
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
