import 'package:flutter/foundation.dart';
import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../auth/data/auth_api.dart';
import '../../financial_setup/data/financial_setup_api.dart';
import '../../transactions/data/transactions_api.dart';
import 'finance_summary.dart';

class HomeController extends ChangeNotifier {
  HomeController(this.api, {this.demoSummary});
  final Future<FinanceSummary?> Function()? demoSummary;
  final RantauApi api;
  FinanceSummary? summary;
  String? name;
  List<SetupObligation> obligations = [];
  List<FinanceTransaction> recent = [];
  bool busy = true;
  String? error;
  String? obligationsError;
  String? historyError;
  String? profileError;
  bool _disposed = false;
  int _generation = 0;
  int _mutation = 0;
  int _historyVersion = 0;
  int _obligationsVersion = 0;

  Future<void> load() async {
    final generation = ++_generation;
    final mutation = _mutation;
    final obligationsVersion = ++_obligationsVersion;
    busy = true;
    error = null;
    notifyListeners();
    bool current() => !_disposed && generation == _generation;
    await Future.wait<void>([
      (() async {
        try {
          final result = !api.signedIn && demoSummary != null
              ? await demoSummary!()
              : await FinancialSetupApi(api).summary();
          if (current() && mutation == _mutation) summary = result;
        } catch (e) {
          if (current()) error = authErrorMessage(e);
        }
      })(),
      (() async {
        if (!api.signedIn) return;
        try {
          final result = await AuthApi(api).me();
          if (current()) {
            name = result.name;
            profileError = null;
          }
        } catch (e) {
          if (current()) profileError = authErrorMessage(e);
        }
      })(),
      (() async {
        if (!api.signedIn) return;
        try {
          final data = RantauApi.data(
            await api.request(
              'GET',
              '/api/v1/finance/obligations?status=PENDING',
              private: true,
            ),
          );
          final items = (data['items'] as List)
              .map((e) => SetupObligation.fromJson(e as Map<String, dynamic>))
              .toList();
          items.sort((a, b) => (a.dueDate ?? '').compareTo(b.dueDate ?? ''));
          if (current() && obligationsVersion == _obligationsVersion) {
            obligations = items;
            obligationsError = null;
          }
        } catch (e) {
          if (current() && obligationsVersion == _obligationsVersion) {
            obligationsError = authErrorMessage(e);
          }
        }
      })(),
      refreshHistory(generation: generation),
    ]);
    if (current()) {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> refreshHistory({int? generation}) async {
    if (!api.signedIn) return;
    final historyVersion = ++_historyVersion;
    try {
      final result = await TransactionsApi(api).list();
      if (_disposed ||
          historyVersion != _historyVersion ||
          (generation != null && generation != _generation)) {
        return;
      }
      recent = result.items;
      historyError = null;
    } catch (e) {
      if (_disposed ||
          historyVersion != _historyVersion ||
          (generation != null && generation != _generation)) {
        return;
      }
      historyError = authErrorMessage(e);
    }
    if (!_disposed) notifyListeners();
  }

  void replaceHistory(List<FinanceTransaction> items, {String? error}) {
    if (_disposed) return;
    _historyVersion++;
    if (error == null) recent = List.of(items);
    historyError = error;
    notifyListeners();
  }

  void replaceObligations(List<SetupObligation> items, {String? error}) {
    if (_disposed) return;
    _obligationsVersion++;
    if (error == null) obligations = List.of(items);
    obligationsError = error;
    notifyListeners();
  }

  void rename(String value) {
    if (_disposed) return;
    name = value;
    notifyListeners();
  }

  void apply(TransactionMutation mutation) => applySummary(mutation.summary);

  void applySummary(FinanceSummary? value) {
    _mutation++;
    summary = value;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
