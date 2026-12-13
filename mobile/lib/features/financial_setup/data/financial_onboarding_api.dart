import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary.dart';
import 'financial_setup_api.dart';

class FinancialOnboardingContext {
  const FinancialOnboardingContext({
    required this.today,
    required this.setup,
    required this.carryOver,
  });
  final DateTime today;
  final SetupDraft? setup;
  final List<SetupObligation> carryOver;
}

class FinancialOnboardingApi {
  FinancialOnboardingApi(this.api) : _setup = FinancialSetupApi(api);
  final RantauApi api;
  final FinancialSetupApi _setup;

  Future<FinancialOnboardingContext> load() async {
    final response = await api.request(
      'GET',
      '/api/v1/finance/setup',
      private: true,
    );
    final payload = RantauApi.data(response);
    final setup = payload['setup'] as Map<String, dynamic>?;
    final carryOver = payload['carry_over'] as List<dynamic>? ?? const [];
    return FinancialOnboardingContext(
      today: DateTime.parse(payload['today'] as String),
      setup: setup == null ? null : SetupDraft.fromJson(setup),
      carryOver: List.unmodifiable(
        carryOver.map(
          (item) => SetupObligation.fromJson(item as Map<String, dynamic>),
        ),
      ),
    );
  }

  Future<FinanceSummary> preview(SetupDraft draft) => _setup.preview(draft);
  Future<void> save(SetupDraft draft) => _setup.save(draft);
}
