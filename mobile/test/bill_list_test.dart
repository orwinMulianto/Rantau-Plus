import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/features/financial_setup/data/financial_onboarding_api.dart';
import 'package:rantau_plus/features/plans/data/obligations_api.dart';
import 'package:rantau_plus/features/plans/data/plans_controller.dart';
import 'package:rantau_plus/features/plans/data/reminder_repository.dart';
import 'package:rantau_plus/features/plans/presentation/bill_detail_page.dart';
import 'package:rantau_plus/features/plans/presentation/plans_page.dart';

import 'test_helpers.dart';

class _NoReminders implements ReminderRepository {
  @override
  bool get available => true;
  @override
  Future<List<LifeReminder>> load() async => [];
  @override
  Future<LifeReminder> create(ReminderDraft draft) =>
      throw UnimplementedError();
  @override
  Future<void> complete(String id) async {}
  @override
  Future<void> delete(String id) async {}
}

Map<String, Object?> billJson(
  String id,
  String name,
  String due, {
  int amount = 25000,
  String status = 'PENDING',
  String? frequency,
  String? paidDate,
}) => {
  'id': id,
  'name': name,
  'amount': amount,
  'due_date': due,
  'status': status,
  'note': null,
  'frequency': frequency,
  'from_setup': false,
  'paid_date': paidDate,
  'paid_transaction_id': status == 'PAID' ? 'tx-$id' : null,
};

Bill bill(String due, {String? frequency}) =>
    Bill.fromJson(billJson('b', 'Kos', due, frequency: frequency));

final today = DateTime.utc(2026, 12, 18);

void main() {
  group('billGroup', () {
    test('splits unpaid bills into overdue, next 7 days and later', () {
      expect(billGroup(bill('2026-12-17'), today), BillGroup.overdue);
      expect(billGroup(bill('2026-12-18'), today), BillGroup.soon);
      expect(billGroup(bill('2026-12-25'), today), BillGroup.soon);
      expect(billGroup(bill('2026-12-26'), today), BillGroup.later);
    });
  });

  group('nextBillDueDate', () {
    test('mirrors the backend schedule for recurring bills', () {
      expect(
        nextBillDueDate(bill('2026-12-27', frequency: 'WEEKLY')),
        '2027-01-03',
      );
      expect(
        nextBillDueDate(bill('2026-12-18', frequency: 'MONTHLY')),
        '2027-01-18',
      );
      // A monthly date past the end of the next month moves to its last day.
      expect(
        nextBillDueDate(bill('2027-01-31', frequency: 'MONTHLY')),
        '2027-02-28',
      );
      expect(nextBillDueDate(bill('2026-12-18')), isNull);
    });
  });

  testWidgets(
    'bill list groups unpaid bills and hides paid ones behind a toggle',
    (tester) async {
      tester.useTallScreen();
      final api = await signedInApi((request) async {
        switch (request.url.path) {
          case '/api/v1/finance/setup':
            return payload({
              'today': '2026-12-18',
              'setup': {
                'opening_balance': 2000000,
                'next_income_date': '2027-01-10',
                'reserve_amount': 0,
                'obligations': <Object>[],
              },
              'carry_over': <Object>[],
            });
          case '/api/v1/finance/obligations':
            return payload({
              'items': [
                billJson('late', 'Bayar Laundry', '2026-12-15'),
                billJson(
                  'soon',
                  'Beli Kuota Internet',
                  '2027-01-03',
                  frequency: 'WEEKLY',
                ),
                billJson(
                  'kos',
                  'Bayar Kos',
                  '2026-12-20',
                  amount: 900000,
                  frequency: 'MONTHLY',
                ),
                billJson(
                  'paid',
                  'Beli Kuota Internet',
                  '2026-12-27',
                  status: 'PAID',
                  frequency: 'WEEKLY',
                  paidDate: '2026-12-18',
                ),
              ],
              'total_pending': 935000,
            });
        }
        return apiError(404, 'NOT_FOUND', 'tidak diharapkan');
      });
      final controller = PlansController(
        billsApi: ObligationsApi(api),
        setupApi: FinancialOnboardingApi(api),
        reminderRepository: _NoReminders(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: PlansPage(
              controller: controller,
              onAddBill: () {},
              onAddReminder: () {},
              onOpenBill: (_) {},
              onOpenReminder: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The old Semua/Lunas/Belum Lunas filter is gone.
      expect(find.text('Belum Lunas'), findsNothing);
      expect(find.text('Semua'), findsNothing);

      for (final group in ['overdue', 'soon', 'later']) {
        expect(find.byKey(Key('bill-group-$group')), findsOneWidget);
      }
      // Overdue comes first, then the next 7 days, then later.
      double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
      expect(top('bill-late'), lessThan(top('bill-kos')));
      expect(top('bill-kos'), lessThan(top('bill-soon')));
      expect(find.text('Setiap minggu'), findsOneWidget);
      expect(find.text('Setiap bulan'), findsOneWidget);

      // Paid bills stay collapsed until the toggle is opened.
      expect(find.byKey(const Key('bill-paid')), findsNothing);
      expect(find.text('Sudah lunas (1)'), findsOneWidget);
      await tester.tapKey('bill-paid-toggle');

      final paid = find.byKey(const Key('bill-paid'));
      expect(paid, findsOneWidget);
      // Paid rows show the payment date and a Lunas badge, not the due date.
      expect(
        find.descendant(of: paid, matching: find.text('Dibayar 18 Des')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: paid, matching: find.text('Lunas')),
        findsOneWidget,
      );
      expect(find.textContaining('27 Des'), findsNothing);
    },
  );

  testWidgets('paying a recurring bill early warns and shows the next bill', (
    tester,
  ) async {
    tester.useTallScreen();
    var payCalls = 0;
    final api = await signedInApi((request) async {
      if (request.method == 'POST' &&
          request.url.path == '/api/v1/finance/obligations/soon/pay') {
        payCalls++;
        return payload({
          'obligation': billJson(
            'soon',
            'Beli Kuota Internet',
            '2027-01-03',
            status: 'PAID',
            frequency: 'WEEKLY',
            paidDate: '2026-12-18',
          ),
          'transaction': <String, Object?>{},
          'next': billJson(
            'next',
            'Beli Kuota Internet',
            '2027-01-10',
            frequency: 'WEEKLY',
          ),
          'summary': null,
        });
      }
      return apiError(404, 'NOT_FOUND', 'tidak diharapkan');
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BillDetailPage(
          item: Bill.fromJson(
            billJson(
              'soon',
              'Beli Kuota Internet',
              '2027-01-03',
              frequency: 'WEEKLY',
            ),
          ),
          api: ObligationsApi(api),
          today: today,
          onChanged: (_, _) {},
          onDeleted: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tapKey('bill-mark-paid');
    // Due 16 days from now, so the dialog asks before paying early and
    // names the bill the backend will create next.
    expect(find.text('Bayar lebih awal?'), findsOneWidget);
    expect(
      find.textContaining('Tagihan ini baru jatuh tempo 3 Jan.'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Tagihan berikutnya jatuh tempo 10 Jan akan dibuat otomatis.',
      ),
      findsOneWidget,
    );

    await tester.tapText('Ya, Sudah Lunas');
    expect(payCalls, 1);
    expect(find.byKey(const Key('bill-next')), findsOneWidget);
    expect(find.text('Dibayar 18 Des'), findsOneWidget);
  });
}
