import '../core/localization/app_language.dart';
import '../l10n/generated/app_localizations.dart';
import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/core/widgets/auth_widgets.dart';
import 'package:rantau_plus/features/auth/presentation/login_page.dart';
import 'package:rantau_plus/features/auth/presentation/register_page.dart';
import 'package:rantau_plus/features/auth/presentation/password_recovery_page.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary_api.dart';
import 'package:rantau_plus/features/financial_setup/data/financial_onboarding_api.dart';
import 'package:rantau_plus/features/financial_setup/presentation/financial_onboarding_page.dart';
import 'package:rantau_plus/features/onboarding/presentation/onboarding_flow.dart';
import 'package:rantau_plus/features/onboarding/presentation/splash_page.dart';
import 'rantau_app.dart';
import '../features/plans/data/http_reminder_repository.dart';
import '../features/plans/data/reminder_notifications.dart';
import '../features/profile/data/http_account_repository.dart';

enum _Phase { restoring, welcome, checking, setup, failed, ready }

class AuthFrontendApp extends StatefulWidget {
  const AuthFrontendApp({
    super.key,
    required this.api,
    required this.summaryApi,
  });
  final RantauApi api;
  final FinanceSummaryApi summaryApi;
  @override
  State<AuthFrontendApp> createState() => _AuthFrontendAppState();
}

class _AuthFrontendAppState extends State<AuthFrontendApp> {
  _Phase _phase = _Phase.restoring;
  GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  FinancialOnboardingContext? _setup;
  String? _message;

  @override
  void initState() {
    super.initState();
    widget.api.addListener(_sessionChanged);
    unawaited(_restore());
  }

  @override
  void dispose() {
    widget.api.removeListener(_sessionChanged);
    super.dispose();
  }

  void _sessionChanged() {
    if (!mounted || widget.api.signedIn) return;
    if (_phase == _Phase.ready || _phase == _Phase.setup) {
      _setup = null;
      _message = null;
      // Pengingat akun ini tidak boleh muncul setelah keluar.
      unawaited(ReminderAlerts.cancelAll());
      _transition(_Phase.welcome);
    }
  }

  void _transition(_Phase phase) {
    if (!mounted) return;
    if (phase == _Phase.ready && _phase != _Phase.ready) {
      unawaited(_syncReminders());
    }
    setState(() {
      _phase = phase;
      // A new navigator prevents an old login route covering the next phase.
      _navigator = GlobalKey<NavigatorState>();
    });
  }

  /// Menjadwalkan ulang notifikasi pengingat setiap kali masuk ke aplikasi,
  /// meskipun pengguna tidak membuka tab Rencana.
  Future<void> _syncReminders() async {
    try {
      final items = await HttpReminderRepository(widget.api).load();
      if (mounted && widget.api.signedIn) await ReminderAlerts.sync(items);
    } catch (_) {
      // Jadwal lama tetap berlaku; dicoba lagi saat tab Rencana dimuat.
    }
  }

  Future<void> _restore() async {
    _transition(_Phase.restoring);
    try {
      final restored = await widget.api.restoreSession();
      if (!mounted) return;
      if (restored) {
        await _checkSetup();
      } else {
        _transition(_Phase.welcome);
      }
    } catch (error) {
      if (!mounted) return;
      _message = authErrorMessage(error);
      _transition(_Phase.failed);
    }
  }

  Future<void> _checkSetup() async {
    _transition(_Phase.checking);
    try {
      final data = await FinancialOnboardingApi(widget.api).load();
      if (!mounted) return;
      _setup = data;
      _transition(data.setup == null ? _Phase.setup : _Phase.ready);
    } catch (error) {
      if (!mounted) return;
      _message = authErrorMessage(error);
      _transition(_Phase.failed);
    }
  }

  void _authenticated() => unawaited(_checkSetup());

  void _showLogin() {
    final nav = _navigator.currentState;
    if (nav == null) return;
    nav.popUntil((route) => route.isFirst);
    nav.push<void>(
      MaterialPageRoute(
        builder: (context) => LoginPage(
          api: widget.api,
          onAuthenticated: _authenticated,
          onRegister: _showRegister,
          onForgotPassword: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => PasswordRecoveryPage(api: widget.api),
            ),
          ),
        ),
      ),
    );
  }

  void _showRegister() {
    final nav = _navigator.currentState;
    if (nav == null) return;
    nav.popUntil((route) => route.isFirst);
    nav.push<void>(
      MaterialPageRoute(
        builder: (_) => RegisterPage(
          api: widget.api,
          onAuthenticated: _authenticated,
          onSignIn: _showLogin,
        ),
      ),
    );
  }

  void _begin(bool register) {
    if (widget.api.signedIn) {
      _authenticated();
      return;
    }
    if (register) {
      _showRegister();
    } else {
      _showLogin();
    }
  }

  Future<void> _signInAgain() async {
    _transition(_Phase.checking);
    try {
      await widget.api.clearSession();
      _setup = null;
      _transition(_Phase.welcome);
    } catch (error) {
      if (!mounted) return;
      _message = authErrorMessage(error);
      _transition(_Phase.failed);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppLanguage.instance,
    builder: (context, _) => _buildApp(context),
  );

  Widget _buildApp(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    if (_phase == _Phase.ready) {
      return RantauApp(
        key: const ValueKey('authenticated-app'),
        api: widget.api,
        summaryApi: widget.summaryApi,
        accountRepository: HttpAccountRepository(widget.api),
        reminders: HttpReminderRepository(widget.api),
      );
    }
    return MaterialApp(
      key: ValueKey(_phase),
      navigatorKey: _navigator,
      title: 'Rantau+',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: AppLanguage.instance.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: switch (_phase) {
        _Phase.restoring || _Phase.checking => _LoadingSplash(
          label: _phase == _Phase.restoring
              ? tr("Memulihkan sesi…")
              : tr("Memeriksa pengaturan…"),
        ),
        _Phase.welcome => OnboardingFlow(
          onGetStarted: () => _begin(true),
          onSignIn: () => _begin(false),
        ),
        _Phase.setup => FinancialOnboardingPage(
          api: FinancialOnboardingApi(widget.api),
          data: _setup!,
          onComplete: () => _transition(_Phase.ready),
          onExit: () => _transition(_Phase.welcome),
        ),
        _Phase.failed => AuthPageScaffold(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthHeading(
                tr("Belum Dapat Melanjutkan"),
                tr(
                  "Data dan sesi akan diperiksa kembali saat koneksi tersedia.",
                ),
              ),
              const SizedBox(height: 24),
              RantauNotice(_message ?? tr("Silakan coba lagi."), error: true),
              const SizedBox(height: 24),
              AuthPrimaryButton(
                label: tr("Coba Lagi"),
                onPressed: () {
                  if (widget.api.signedIn) {
                    unawaited(_checkSetup());
                  } else {
                    unawaited(_restore());
                  }
                },
              ),
              TextButton(
                onPressed: _signInAgain,
                child: Text(tr("Masuk dengan akun lain")),
              ),
            ],
          ),
        ),
        _Phase.ready => const SizedBox.shrink(),
      },
    );
  }
}

class _LoadingSplash extends StatelessWidget {
  const _LoadingSplash({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: SplashPage()),
        Positioned(
          left: 24,
          right: 24,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
          child: Semantics(
            liveRegion: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
