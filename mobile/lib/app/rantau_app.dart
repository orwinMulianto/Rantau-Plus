import 'package:flutter/material.dart';

import '../core/network/rantau_api.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/data/auth_api.dart';
import '../features/auth/presentation/sign_in_page.dart';
import '../features/auth/presentation/splash_page.dart';
import '../features/dashboard/data/finance_summary_api.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/financial_setup/data/financial_setup_api.dart';
import '../features/financial_setup/presentation/financial_setup_page.dart';
import '../features/financial_setup/presentation/setup_sign_in_page.dart';
import 'app_shell.dart';

class RantauApp extends StatelessWidget {
  const RantauApp({super.key, required this.summaryApi, required this.api});

  final FinanceSummaryApi summaryApi;
  final RantauApi api;

  @override
  Widget build(BuildContext context) {
    final setupApi = FinancialSetupApi(api);

    Future<bool> signIn(BuildContext context) async {
      if (api.signedIn) return true;

      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (context) => SetupSignInPage(api: api)),
      );

      return result == true;
    }

    Future<bool> openSetup(BuildContext context) async {
      if (!await signIn(context) || !context.mounted) {
        return false;
      }

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => FinancialSetupPage(api: setupApi),
        ),
      );

      if (saved == true && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengaturan keuangan disimpan.')),
        );
      }

      return saved == true;
    }

    Future<bool> openRecord(BuildContext context) async {
      final previouslySignedIn = api.signedIn;
      var setupSaved = false;

      try {
        if (!await signIn(context) || !context.mounted) {
          return api.signedIn != previouslySignedIn;
        }

        final settings = await setupApi.load();

        if (!context.mounted) return false;

        if (settings.setup == null) {
          setupSaved = await openSetup(context);
        } else {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (context) =>
                  const FeaturePlaceholderPage(title: 'Catat transaksi'),
            ),
          );
        }
      } catch (error) {
        if (context.mounted) {
          final message = error is ApiFailure
              ? error.message
              : 'Gagal terhubung. Tekan Catat untuk mencoba lagi.';

          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
        }
      }

      return setupSaved || api.signedIn != previouslySignedIn;
    }

    return MaterialApp(
      title: 'Rantau+',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: AppShell(
        openRecord: openRecord,
        dashboardBuilder: (revision) => DashboardPage(
          refreshRevision: revision,
          loadSummary: () =>
              api.signedIn ? setupApi.summary() : summaryApi.fetch(),
          isDemo: () => !api.signedIn,
          openSetup: (context) async {
            await openSetup(context);
          },
          openCompanion: (context) => showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (context) => CompanionSheet(api: api, signIn: signIn),
          ),
        ),
      ),
    );
  }
}

enum _Stage { restoring, offline, signedOut, demo, signedIn }

/// Memilih layar awal dari status sesi: splash saat memulihkan sesi, Masuk,
/// mode demo, atau kerangka aplikasi.
class _SessionGate extends StatefulWidget {
  const _SessionGate({required this.api, required this.summaryApi});

  final RantauApi api;
  final FinanceSummaryApi summaryApi;

  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  late final _authApi = AuthApi(widget.api);
  _Stage _stage = _Stage.restoring;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    widget.api.addListener(_onSessionChanged);
    _restore();
  }

  @override
  void dispose() {
    widget.api.removeListener(_onSessionChanged);
    super.dispose();
  }

  Future<void> _restore() async {
    setState(() {
      _stage = _Stage.restoring;
      _restoreError = null;
    });
    _Stage next;
    try {
      next = await widget.api.restore() ? _Stage.signedIn : _Stage.signedOut;
    } catch (error) {
      _restoreError = describeError(error);
      next = _Stage.offline;
    }
    if (mounted) setState(() => _stage = next);
  }

  void _onSessionChanged() {
    // Hasil pemulihan sesi ditangani oleh _restore.
    if (_stage == _Stage.restoring) return;
    _go(widget.api.signedIn ? _Stage.signedIn : _Stage.signedOut);
  }

  void _go(_Stage stage) {
    if (!mounted || stage == _stage) return;
    // Tutup layar yang ditumpuk (form auth, setup, lembar Companion) agar
    // tidak ada layar dari sesi sebelumnya yang tertinggal.
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _stage = stage);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_stage) {
      _Stage.restoring => const SplashPage(),
      _Stage.offline => SplashPage(
        error: _restoreError,
        onRetry: _restore,
        onSignIn: () => _go(_Stage.signedOut),
      ),
      _Stage.signedOut => SignInPage(
        api: widget.api,
        authApi: _authApi,
        onDemo: () => _go(_Stage.demo),
      ),
      _Stage.demo || _Stage.signedIn => AppShell(
        key: ValueKey(_stage),
        api: widget.api,
        authApi: _authApi,
        summaryApi: widget.summaryApi,
        demo: _stage == _Stage.demo,
        onExitDemo: () => _go(_Stage.signedOut),
      ),
    };
  }
}
