import 'package:rantau_plus/l10n/app_strings.dart';

import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import 'reminder_repository.dart';

/// iOS hanya menyimpan 64 notifikasi terjadwal per aplikasi.
const maxScheduledReminders = 50;

/// Notifikasi perangkat untuk satu pengingat. [at] adalah waktu absolut.
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
  });
  final int id;
  final String title, body;
  final DateTime at;
}

/// ID notifikasi yang stabil dari UUID pengingat (FNV-1a 31 bit, bukan 0).
int reminderNotificationId(String reminderId) {
  var hash = 0x811c9dc5;
  for (final unit in reminderId.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  final id = hash & 0x7fffffff;
  return id == 0 ? 1 : id;
}

/// Notifikasi untuk pengingat yang belum selesai dan belum lewat: muncul
/// [LifeReminder.leadMinutes] sebelum jatuh tempo, atau saat jatuh tempo jika
/// jeda itu sudah lewat. Hanya [limit] yang terdekat, urut dari yang terdekat.
List<ScheduledReminder> planReminderNotifications(
  Iterable<LifeReminder> reminders, {
  required DateTime now,
  int limit = maxScheduledReminders,
}) {
  final plan = <ScheduledReminder>[];
  for (final item in reminders) {
    if (item.completed || !item.dueAt.isAfter(now)) continue;
    final early = item.dueAt.subtract(Duration(minutes: item.leadMinutes));
    final local = item.dueAt.toLocal();
    final clock =
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    plan.add(
      ScheduledReminder(
        id: reminderNotificationId(item.id),
        title: item.title,
        body: tr("Jatuh tempo {p0}", [
          '${financeDate(dateKey(local))} · $clock',
        ]),
        at: early.isAfter(now) ? early : item.dueAt,
      ),
    );
  }
  plan.sort((a, b) => a.at.compareTo(b.at));
  return plan.take(limit).toList(growable: false);
}

/// Penjadwal notifikasi perangkat. Implementasi plugin ada di
/// `local_reminder_notifications.dart`.
abstract interface class ReminderNotifications {
  /// Meminta izin notifikasi; true jika diizinkan.
  Future<bool> requestPermission();

  /// Mengganti seluruh jadwal pengingat dengan [items].
  Future<void> replaceAll(List<ScheduledReminder> items);

  Future<void> cancelAll();
}

/// Tidak menjadwalkan apa pun. Dipakai di tes dan sebelum inisialisasi.
class DisabledReminderNotifications implements ReminderNotifications {
  const DisabledReminderNotifications();
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> replaceAll(List<ScheduledReminder> items) async {}
  @override
  Future<void> cancelAll() async {}
}

/// Penjadwal yang dipakai aplikasi; diisi saat aplikasi dimulai.
abstract final class ReminderAlerts {
  static ReminderNotifications current = const DisabledReminderNotifications();

  /// Menjadwalkan ulang notifikasi dari daftar pengingat terbaru. Kegagalan
  /// penjadwalan tidak boleh mengganggu layar, jadi diabaikan.
  static Future<void> sync(Iterable<LifeReminder> reminders) async {
    try {
      await current.replaceAll(
        planReminderNotifications(reminders, now: DateTime.now()),
      );
    } catch (_) {}
  }

  static Future<void> cancelAll() async {
    try {
      await current.cancelAll();
    } catch (_) {}
  }

  static Future<bool> requestPermission() async {
    try {
      return await current.requestPermission();
    } catch (_) {
      return false;
    }
  }
}
