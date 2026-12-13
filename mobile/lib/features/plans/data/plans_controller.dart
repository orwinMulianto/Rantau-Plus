import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../financial_setup/data/financial_onboarding_api.dart';
import 'obligations_api.dart';
import 'reminder_notifications.dart';
import 'reminder_repository.dart';

class PlansController extends ChangeNotifier {
  PlansController({
    required this.billsApi,
    required this.setupApi,
    required this.reminderRepository,
  });
  final ObligationsApi billsApi;
  final FinancialOnboardingApi setupApi;
  final ReminderRepository reminderRepository;
  List<Bill> bills = [];
  List<LifeReminder> reminders = [];
  int? totalPending;
  int billFilter = 0, reminderFilter = 0;
  DateTime? today;
  bool billsBusy = true, remindersBusy = true;
  String? billsError, remindersError, dateError;
  int _billsVersion = 0, _remindersVersion = 0, _dateVersion = 0;
  bool _disposed = false;

  void selectBillFilter(int value) {
    billFilter = value;
    notifyListeners();
  }

  void selectReminderFilter(int value) {
    reminderFilter = value;
    notifyListeners();
  }

  Future<void> load() =>
      Future.wait([loadBills(), loadToday(), loadReminders()]);

  Future<void> loadBills() async {
    final version = ++_billsVersion;
    bool current() => !_disposed && version == _billsVersion;
    billsBusy = true;
    notifyListeners();
    try {
      final result = await billsApi.load();
      if (current()) {
        bills = result.items;
        totalPending = result.totalPending;
        billsError = null;
      }
    } catch (error) {
      if (current()) billsError = authErrorMessage(error);
    } finally {
      if (current()) {
        billsBusy = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadToday() async {
    final version = ++_dateVersion;
    try {
      final result = await setupApi.load();
      if (!_disposed && version == _dateVersion) {
        today = result.today;
        dateError = null;
      }
    } catch (error) {
      if (!_disposed && version == _dateVersion) {
        dateError = authErrorMessage(error);
      }
    }
    if (!_disposed && version == _dateVersion) notifyListeners();
  }

  Future<void> loadReminders() async {
    final version = ++_remindersVersion;
    bool current() => !_disposed && version == _remindersVersion;
    remindersBusy = true;
    notifyListeners();
    try {
      final result = await reminderRepository.load();
      if (current()) {
        reminders = result;
        remindersError = null;
        unawaited(ReminderAlerts.sync(result));
      }
    } catch (error) {
      if (current()) {
        remindersError = error is ReminderUnavailable
            ? ReminderUnavailable.message
            : authErrorMessage(error);
      }
    } finally {
      if (current()) {
        remindersBusy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _billsVersion++;
    _remindersVersion++;
    _dateVersion++;
    super.dispose();
  }
}
