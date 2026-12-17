import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../core/network/rantau_api.dart';
import '../core/widgets/auth_widgets.dart';
import '../core/widgets/finance_widgets.dart';
import '../core/widgets/rantau_bottom_bar.dart';
import '../features/ai_companion/presentation/companion_page.dart';
import '../features/auth/data/auth_api.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/password_recovery_page.dart';
import '../features/auth/presentation/register_page.dart';
import '../features/dashboard/data/finance_summary_api.dart';
import '../features/dashboard/data/home_controller.dart';
import '../features/dashboard/presentation/home_dashboard_page.dart';
import '../features/dashboard/presentation/finance_insight_page.dart';
import '../features/dashboard/presentation/savings_simulation_page.dart';
import '../features/profile/data/account_repository.dart';
import '../features/financial_setup/data/financial_onboarding_api.dart';
import '../features/financial_setup/presentation/financial_onboarding_page.dart';
import '../features/food/data/food_api.dart';
import '../features/food/presentation/food_page.dart';
import '../features/food/presentation/food_detail_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/financial_setup/data/financial_setup_api.dart';
import '../features/plans/data/obligations_api.dart';
import '../features/plans/data/plans_controller.dart';
import '../features/plans/data/reminder_repository.dart';
import '../features/plans/presentation/plans_page.dart';
import '../features/plans/presentation/bill_form_page.dart';
import '../features/plans/presentation/bill_detail_page.dart';
import '../features/plans/presentation/reminder_form_page.dart';
import '../features/plans/presentation/reminder_detail_sheet.dart';

import '../features/transactions/data/transactions_api.dart';
import '../features/transactions/data/transactions_controller.dart';
import '../features/transactions/presentation/transactions_page.dart';
import '../features/transactions/presentation/transaction_form_page.dart';
import '../features/transactions/presentation/transaction_detail_page.dart';
import '../features/transactions/presentation/transaction_success_page.dart';

class FinanceWorkspace extends StatefulWidget {
  const FinanceWorkspace({
    super.key,
    required this.api,
    required this.summaryApi,
    this.reminders = const UnavailableReminderRepository(),
    this.initialIndex = 0,
    this.accountRepository,
  }) : assert(
         initialIndex == 0 ||
             initialIndex == 1 ||
             initialIndex == 3 ||
             initialIndex == 4,
       );
  final RantauApi api;
  final FinanceSummaryApi summaryApi;
  final ReminderRepository reminders;
  final int initialIndex;
  final AccountRepository? accountRepository;
  @override
  State<FinanceWorkspace> createState() => _FinanceWorkspaceState();
}

class _FinanceWorkspaceState extends State<FinanceWorkspace> {
  final _navigator = GlobalKey<NavigatorState>();
  final _navigation = _WorkspaceNavigation();
  late final ValueNotifier<int> _selected;
  late final HomeController _home;
  late final TransactionsController _transactions;
  late final PlansController _plans;
  bool _openingRecord = false;
  NavigatorState get _nav => _navigator.currentState!;
  @override
  void initState() {
    super.initState();
    _selected = ValueNotifier<int>(widget.initialIndex);
    _home = HomeController(widget.api, demoSummary: widget.summaryApi.fetch);
    _plans = PlansController(
      billsApi: ObligationsApi(widget.api),
      setupApi: FinancialOnboardingApi(widget.api),
      reminderRepository: widget.reminders,
    );
    _transactions = TransactionsController(TransactionsApi(widget.api));
    unawaited(_home.load());
  }

  @override
  void dispose() {
    _selected.dispose();
    _home.dispose();
    _transactions.dispose();
    _plans.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (_navigation.top?.popDisposition == RoutePopDisposition.doNotPop) {
      unawaited(_nav.maybePop());
      return;
    }
    _nav.popUntil((route) => route.isFirst);
    _selected.value = index;
  }

  Future<bool> _signIn(BuildContext context) async {
    if (widget.api.signedIn) return true;
    final nav = Navigator.of(context);
    late final MaterialPageRoute<bool> route;
    void complete() {
      nav.popUntil((r) => r == route);
      nav.pop(true);
    }

    void login() => nav.popUntil((r) => r == route);
    route = MaterialPageRoute<bool>(
      settings: const RouteSettings(name: '/auth/login'),
      builder: (_) => LoginPage(
        api: widget.api,
        onAuthenticated: complete,
        onForgotPassword: () => nav.push<void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/auth/recovery'),
            builder: (_) => PasswordRecoveryPage(api: widget.api),
          ),
        ),
        onRegister: () => nav.push<void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/auth/register'),
            builder: (_) => RegisterPage(
              api: widget.api,
              onAuthenticated: complete,
              onSignIn: login,
            ),
          ),
        ),
      ),
    );
    final result = await nav.push<bool>(route);
    if (result == true && mounted) await _home.load();
    return result == true && widget.api.signedIn;
  }

  Future<void> _setup() async {
    try {
      if (!await _signIn(_nav.context) || !mounted) return;
      final data = await FinancialOnboardingApi(widget.api).load();
      if (!mounted) return;
      final saved = await _nav.push<bool>(
        MaterialPageRoute(
          builder: (context) => FinancialOnboardingPage(
            api: FinancialOnboardingApi(widget.api),
            data: data,
            onComplete: () => Navigator.pop(context, true),
            onExit: () => Navigator.pop(context, false),
          ),
        ),
      );
      if (saved == true && mounted) await _home.load();
    } catch (e) {
      _showError(e);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
  }

  Future<void> _record({FinanceTransaction? initial}) async {
    if (_openingRecord) return;
    _openingRecord = true;
    try {
      if (!await _signIn(_nav.context) || !mounted) return;
      _selected.value = 1;
      await _nav.push<void>(
        MaterialPageRoute(
          builder: (_) => TransactionFormPage(
            api: widget.api,
            initial: initial,
            periodStart: _home.summary?.startDate,
            onSetup: _setup,
            onSaved: (mutation) => _saved(mutation, edited: initial != null),
          ),
        ),
      );
    } finally {
      _openingRecord = false;
    }
  }

  Future<void> _refreshTransactionLists() async {
    if (_transactions.query.isEmpty &&
        _transactions.type == null &&
        _transactions.categoryId == null) {
      await _transactions.reload();
      if (mounted) {
        _home.replaceHistory(_transactions.items, error: _transactions.error);
      }
    } else {
      await Future.wait([_home.refreshHistory(), _transactions.reload()]);
    }
  }

  void _saved(TransactionMutation mutation, {required bool edited}) {
    _home.apply(mutation);
    unawaited(_refreshTransactionLists());
    final item = mutation.transaction!;
    _selected.value = 0;
    _nav.popUntil((route) => route.isFirst);
    _nav.push<void>(
      MaterialPageRoute(
        builder: (_) => TransactionSuccessPage(
          item: item,
          edited: edited,
          onDone: () => _select(_selected.value),
        ),
      ),
    );
  }

  void _detail(FinanceTransaction item) {
    _nav.push<void>(
      MaterialPageRoute(
        builder: (_) => TransactionDetailPage(
          item: item,
          api: TransactionsApi(widget.api),
          onEdit: () => unawaited(_record(initial: item)),
          onDeleted: (mutation) {
            _home.apply(mutation);
            unawaited(_refreshTransactionLists());
            _select(1);
          },
        ),
      ),
    );
  }

  Future<void> _billChanged(BillMutation mutation, {bool paid = false}) async {
    _home.applySummary(mutation.summary);
    await _plans.loadBills();
    if (!mounted) return;
    _home.replaceObligations(
      _plans.bills
          .where((item) => !item.paid)
          .map(
            (item) => SetupObligation(
              id: item.id,
              name: item.name,
              amount: item.amount,
              dueDate: item.dueDate,
            ),
          )
          .toList(),
      error: _plans.billsError,
    );
    if (paid) await _refreshTransactionLists();
  }

  Future<void> _addBill() async {
    if (!await _signIn(_nav.context) || !mounted) return;
    if (_plans.today == null) await _plans.loadToday();
    if (!mounted) return;
    final today = _plans.today;
    if (today == null) {
      _showError(
        ApiFailure(
          _plans.dateError ?? tr("Tanggal akun belum dapat dimuat."),
          503,
        ),
      );
      return;
    }
    _nav.push<void>(
      MaterialPageRoute(
        builder: (_) => BillFormPage(
          api: _plans.billsApi,
          today: today,
          onSaved: (mutation) {
            _plans.selectBillFilter(0);
            _nav.pop();
            unawaited(_billChanged(mutation));
          },
        ),
      ),
    );
  }

  void _openBill(Bill item) {
    _nav.push<void>(
      MaterialPageRoute(
        builder: (_) => BillDetailPage(
          item: item,
          api: _plans.billsApi,
          today: _plans.today,
          onChanged: (mutation, paid) =>
              unawaited(_billChanged(mutation, paid: paid)),
          onDeleted: (mutation) {
            _nav.pop();
            unawaited(_billChanged(mutation));
          },
        ),
      ),
    );
  }

  void _addReminder() {
    _nav.push<void>(
      MaterialPageRoute(
        builder: (_) => ReminderFormPage(
          repository: widget.reminders,
          onSaved: (_) {
            _plans.selectReminderFilter(0);
            _nav.pop();
            unawaited(_plans.loadReminders());
          },
        ),
      ),
    );
  }

  void _openReminder(LifeReminder item) {
    showModalBottomSheet<void>(
      context: _nav.context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ReminderDetailSheet(
        item: item,
        repository: widget.reminders,
        onChanged: () => unawaited(_plans.loadReminders()),
      ),
    );
  }

  Future<void> _food() async {
    if (!await _signIn(_nav.context) || !mounted) return;
    _nav.push<void>(
      MaterialPageRoute(
        builder: (_) => FoodPage(
          api: FoodApi(widget.api),
          onOpen: (place) => _nav.push<void>(
            MaterialPageRoute(builder: (_) => FoodDetailPage(place: place)),
          ),
        ),
      ),
    );
  }

  void _insight(String kind) {
    final summary = _home.summary;
    if (summary == null) return;
    _nav.push<void>(
      MaterialPageRoute(
        builder: (_) => kind == 'simulation'
            ? SavingsSimulationPage(api: widget.api, summary: summary)
            : FinanceInsightPage(
                api: widget.api,
                summary: summary,
                kind: kind,
                onSimulation: () => _insight('simulation'),
                onTransaction: _detail,
              ),
      ),
    );
  }

  void _companion() {
    _nav.push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(
          name: _WorkspaceNavigation.companionRoute,
        ),
        builder: (_) => CompanionPage(
          api: widget.api,
          signIn: _signIn,
          onDaily: () => _insight('daily'),
          onSetup: () => unawaited(_setup()),
          onTransaction: _detail,
        ),
      ),
    );
  }

  Widget _page(int index) => switch (index) {
    0 => HomeDashboardPage(
      controller: _home,
      onTransactions: () => _select(1),
      onRecord: () => unawaited(_record()),
      onFood: () => unawaited(_food()),
      onCompanion: _companion,
      onDailyLimit: () => _insight('daily'),
      onRunway: () => _insight('runway'),
      onSimulation: () => _insight('simulation'),
      onPlans: () => _select(3),
      onSetup: () => unawaited(_setup()),
      onTransaction: _detail,
    ),
    1 =>
      widget.api.signedIn
          ? TransactionsPage(
              controller: _transactions,
              onRecord: () => unawaited(_record()),
              onOpen: _detail,
            )
          : _SignInPrompt(
              onSignIn: () async {
                await _signIn(_nav.context);
                if (mounted) _select(0);
              },
            ),
    3 =>
      widget.api.signedIn
          ? PlansPage(
              controller: _plans,
              onAddBill: () => unawaited(_addBill()),
              onAddReminder: _addReminder,
              onOpenBill: _openBill,
              onOpenReminder: _openReminder,
            )
          : _SignInPrompt(
              title: tr("Masuk untuk melihat rencanamu"),
              message: tr("Tagihan dan pengingat bersifat pribadi."),
              onSignIn: () async {
                await _signIn(_nav.context);
                if (mounted) _select(0);
              },
            ),
    4 => ProfilePage(
      api: widget.api,
      authApi: AuthApi(widget.api),
      repository: widget.accountRepository,
      onPeriod: () => unawaited(_setup()),
      remainingDays: _home.summary?.remainingDays,
      onProfileChanged: (name) {
        _home.rename(name);
        unawaited(_home.load());
        unawaited(_plans.loadToday());
      },
      demo: !widget.api.signedIn,
      onExitDemo: () => unawaited(_signIn(_nav.context)),
    ),
    _ => throw ArgumentError.value(
      index,
      'index',
      'Tujuan navigasi tidak dikenal',
    ),
  };

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _nav.maybePop()) return;
        if (_selected.value != 0) {
          _select(0);
          return;
        }
        if (defaultTargetPlatform == TargetPlatform.android) {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: Navigator(
          key: _navigator,
          observers: [_navigation],
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (_) => _WorkspaceTabs(
              selected: _selected,
              builder: _page,
              api: widget.api,
            ),
          ),
        ),
        bottomNavigationBar: ValueListenableBuilder<int>(
          valueListenable: _selected,
          builder: (_, value, _) => RantauBottomBar(
            currentIndex: value,
            onDestinationSelected: _select,
            onRecord: () => unawaited(_record()),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: ListenableBuilder(
          listenable: _navigation,
          builder: (context, _) => _navigation.showCompanionButton
              ? _CompanionFloatingButton(onPressed: _companion)
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _WorkspaceTabs extends StatefulWidget {
  const _WorkspaceTabs({
    required this.selected,
    required this.builder,
    required this.api,
  });
  final ValueNotifier<int> selected;
  final Widget Function(int) builder;
  final RantauApi api;
  @override
  State<_WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState extends State<_WorkspaceTabs> {
  final _pages = <int, Widget>{};
  bool? _signedIn;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return ListenableBuilder(
      listenable: widget.api,
      builder: (context, _) => ValueListenableBuilder<int>(
        valueListenable: widget.selected,
        builder: (_, index, _) {
          if (_signedIn != widget.api.signedIn) {
            _pages.clear();
            _signedIn = widget.api.signedIn;
          }
          _pages.putIfAbsent(index, () => widget.builder(index));
          final indices = _pages.keys.toList();
          return IndexedStack(
            index: indices.indexOf(index),
            children: [
              for (final key in indices)
                TickerMode(
                  enabled: key == index,
                  child: ExcludeFocus(
                    excluding: key != index,
                    child: _pages[key]!,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  const _SignInPrompt({
    required this.onSignIn,
    this.title = 'Masuk untuk melihat transaksimu',
    this.message = 'Riwayat transaksi bersifat pribadi.',
  });
  final VoidCallback onSignIn;
  final String title, message;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return FinancePage(
      children: [
        FinanceEmpty(
          title: title,
          message: message,
          actionLabel: tr("Masuk"),
          onAction: onSignIn,
        ),
      ],
    );
  }
}

class _WorkspaceNavigation extends NavigatorObserver with ChangeNotifier {
  final _routes = <Route<dynamic>>[];
  Route<dynamic>? get top => _routes.isEmpty ? null : _routes.last;
  bool get showCompanionButton {
    final name = top?.settings.name;
    return name != companionRoute && !(name?.startsWith('/auth/') ?? false);
  }

  static const companionRoute = '/ai-companion';

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    notifyListeners();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    notifyListeners();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    notifyListeners();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0 && newRoute != null) {
      _routes[index] = newRoute;
    } else if (index >= 0) {
      _routes.removeAt(index);
    } else if (newRoute != null) {
      _routes.add(newRoute);
    }
    notifyListeners();
  }
}

class _CompanionFloatingButton extends StatelessWidget {
  const _CompanionFloatingButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 64,
    child: FloatingActionButton(
      heroTag: 'rantau-ai-companion',
      tooltip: tr('Tanya AI'),
      onPressed: onPressed,
      backgroundColor: Colors.transparent,
      elevation: 4,
      shape: const CircleBorder(),
      child: ClipOval(
        child: Image.asset(
          'assets/finance/ai_companion_fab.png',
          width: 64,
          height: 64,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    ),
  );
}
