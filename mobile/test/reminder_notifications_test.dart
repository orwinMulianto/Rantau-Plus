import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/core/auth/token_store.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/features/financial_setup/data/financial_onboarding_api.dart';
import 'package:rantau_plus/features/plans/data/obligations_api.dart';
import 'package:rantau_plus/features/plans/data/plans_controller.dart';
import 'package:rantau_plus/features/plans/data/reminder_notifications.dart';
import 'package:rantau_plus/features/plans/data/reminder_repository.dart';
import 'package:rantau_plus/features/plans/presentation/reminder_form_page.dart';

import 'test_helpers.dart';

class FakeReminderNotifications implements ReminderNotifications {
  final replaced = <List<ScheduledReminder>>[];
  var cancelled = 0;
  var permissionRequests = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> items) async =>
      replaced.add(items);

  @override
  Future<void> cancelAll() async => cancelled++;
}

class _MemoryReminders implements ReminderRepository {
  _MemoryReminders([List<LifeReminder>? items]) : items = items ?? [];
  final List<LifeReminder> items;
  @override
  bool get available => true;
  @override
  Future<List<LifeReminder>> load() async => List.of(items);
  @override
  Future<LifeReminder> create(ReminderDraft draft) async {
    final value = LifeReminder(
      id: 'new-${items.length}',
      title: draft.title,
      category: draft.category,
      dueAt: draft.dueAt,
      leadMinutes: draft.leadMinutes,
    );
    items.add(value);
    return value;
  }

  @override
  Future<void> complete(String id) async {}
  @override
  Future<void> delete(String id) async {}
}

LifeReminder reminder(
  String id,
  DateTime dueAt, {
  int lead = 0,
  bool completed = false,
}) => LifeReminder(
  id: id,
  title: 'Pengingat $id',
  category: 'FINANCE',
  dueAt: dueAt,
  leadMinutes: lead,
  completed: completed,
);

final now = DateTime.utc(2026, 12, 13, 10);

FakeReminderNotifications useFakeNotifications() {
  final fake = FakeReminderNotifications();
  final previous = ReminderAlerts.current;
  ReminderAlerts.current = fake;
  addTearDown(() => ReminderAlerts.current = previous);
  return fake;
}

void main() {
  group('planReminderNotifications', () {
    test('schedules lead time before due and skips done or past items', () {
      final due = DateTime.utc(2026, 12, 20, 2);
      final plan = planReminderNotifications([
        reminder('kos', due, lead: 1440),
        reminder('selesai', due, completed: true),
        reminder('lewat', DateTime.utc(2026, 12, 13, 9)),
        // Jeda sudah lewat, tapi jatuh tempo belum: muncul saat jatuh tempo.
        reminder('mepet', DateTime.utc(2026, 12, 13, 12), lead: 1440),
        reminder('tepat', DateTime.utc(2026, 12, 14, 8)),
      ], now: now);

      expect(plan.map((e) => e.title), [
        'Pengingat mepet',
        'Pengingat tepat',
        'Pengingat kos',
      ]);
      expect(plan.map((e) => e.at.toUtc()), [
        DateTime.utc(2026, 12, 13, 12),
        DateTime.utc(2026, 12, 14, 8),
        DateTime.utc(2026, 12, 19, 2),
      ]);
      final local = due.toLocal();
      final clock =
          '${local.hour.toString().padLeft(2, '0')}:'
          '${local.minute.toString().padLeft(2, '0')}';
      expect(plan.last.body, startsWith('Jatuh tempo '));
      expect(plan.last.body, endsWith(clock));
    });

    test('uses stable distinct ids and keeps the nearest 50', () {
      final many = [
        for (var i = 0; i < 60; i++)
          reminder('id-$i', now.add(Duration(hours: 60 - i))),
      ];
      final plan = planReminderNotifications(many, now: now);

      expect(plan, hasLength(maxScheduledReminders));
      expect(plan.first.title, 'Pengingat id-59');
      expect(plan.map((e) => e.id).toSet(), hasLength(maxScheduledReminders));
      expect(plan.every((e) => e.id > 0), isTrue);
      expect(reminderNotificationId('id-1'), reminderNotificationId('id-1'));
      expect(
        reminderNotificationId('id-1'),
        isNot(reminderNotificationId('id-2')),
      );
    });
  });

  test('loading reminders reschedules their notifications', () async {
    final fake = useFakeNotifications();
    final api = await signedInApi((_) async => http.Response('', 500));
    final controller = PlansController(
      billsApi: ObligationsApi(api),
      setupApi: FinancialOnboardingApi(api),
      reminderRepository: _MemoryReminders([
        reminder('kos', DateTime.now().add(const Duration(days: 3))),
      ]),
    );
    addTearDown(controller.dispose);

    await controller.loadReminders();

    expect(fake.replaced, hasLength(1));
    expect(fake.replaced.single.single.title, 'Pengingat kos');
  });

  testWidgets('signing in schedules reminders and signing out cancels them', (
    tester,
  ) async {
    final fake = useFakeNotifications();
    final due = DateTime.now().toUtc().add(const Duration(days: 2));
    await launchFrontend(
      tester,
      store: MemoryTokenStore('refresh-stored'),
      handle: (request) => switch (request.url.path) {
        '/api/v1/auth/refresh' => payload(tokens('rotated')),
        '/api/v1/auth/logout' => http.Response('', 204),
        '/api/v1/reminders' => payload({
          'items': [
            {
              'id': 'kos',
              'title': 'Bayar kos',
              'category': 'FINANCE',
              'due_at': due.toIso8601String(),
              'lead_minutes': 60,
              'status': 'PENDING',
            },
          ],
          'next_cursor': null,
        }),
        _ => signedInResponse(request),
      },
    );

    expect(fake.replaced, isNotEmpty);
    expect(fake.replaced.last.single.title, 'Bayar kos');
    expect(fake.cancelled, 0);

    await tester.tapText('Profil');
    await tester.tapText('Keluar');
    await tester.tapText('Ya, Keluar');
    await tester.settleFrontend();
    expect(fake.cancelled, 1);
  });

  testWidgets('saving a reminder asks for notification permission', (
    tester,
  ) async {
    final fake = useFakeNotifications();
    tester.useTallScreen();
    LifeReminder? saved;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ReminderFormPage(
            repository: _MemoryReminders(),
            onSaved: (value) => saved = value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(fake.permissionRequests, 0);

    await tester.enterKey('reminder-title', 'Bayar kos');
    await tester.tapKey('reminder-category');
    await tester.tapText('Keuangan');
    // Setelah tersimpan tombol tetap memutar indikator sampai halaman ditutup
    // oleh onSaved, jadi jangan menunggu pumpAndSettle.
    final save = find.byKey(const Key('reminder-save'));
    await tester.ensureVisible(save);
    await tester.tap(save, warnIfMissed: false);
    await tester.pump();
    await tester.pump();

    expect(saved?.title, 'Bayar kos');
    expect(fake.permissionRequests, 1);
  });
}
