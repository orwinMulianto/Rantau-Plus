import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_notifications.dart';

/// Notifikasi lokal perangkat lewat flutter_local_notifications. Jadwal
/// disimpan oleh sistem, jadi tetap muncul saat aplikasi ditutup atau
/// perangkat dinyalakan ulang (Android lewat boot receiver di manifest).
class LocalReminderNotifications implements ReminderNotifications {
  LocalReminderNotifications._(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  // Penjadwalan dijalankan berurutan agar dua sinkronisasi tidak saling
  // menimpa di tengah jalan.
  Future<void> _queue = Future.value();

  static const _channelId = 'reminders';

  /// Menyiapkan plugin tanpa meminta izin; izin diminta lewat
  /// [requestPermission] saat pengguna menyimpan pengingat.
  static Future<LocalReminderNotifications> initialize() async {
    tz_data.initializeTimeZones();
    final plugin = FlutterLocalNotificationsPlugin();
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: darwin,
      ),
    );
    return LocalReminderNotifications._(plugin);
  }

  @override
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> items) => _enqueue(() async {
    await _plugin.cancelAll();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        tr("Pengingat"),
        channelDescription: tr(
          'Notifikasi untuk pengingat yang kamu buat di Rencana.',
        ),
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final item in items) {
      if (!item.at.isAfter(DateTime.now())) continue;
      try {
        await _plugin.zonedSchedule(
          id: item.id,
          title: item.title,
          body: item.body,
          scheduledDate: tz.TZDateTime.from(item.at.toUtc(), tz.UTC),
          notificationDetails: details,
          // Tanpa izin alarm tepat waktu: boleh bergeser beberapa menit.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (_) {
        // Satu jadwal gagal (misalnya waktunya baru saja lewat) tidak
        // boleh membatalkan pengingat lainnya.
      }
    }
  });

  @override
  Future<void> cancelAll() => _enqueue(_plugin.cancelAll);

  Future<void> _enqueue(Future<void> Function() task) {
    final next = _queue.then((_) => task());
    _queue = next.catchError((Object _) {});
    return next;
  }
}
