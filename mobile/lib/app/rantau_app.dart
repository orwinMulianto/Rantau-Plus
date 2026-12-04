import 'package:flutter/material.dart';

import '../core/network/rantau_api.dart';
import '../core/theme/app_theme.dart';
import '../features/dashboard/data/finance_summary_api.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/financial_setup/data/financial_setup_api.dart';
import '../features/financial_setup/presentation/financial_setup_page.dart';
import 'app_shell.dart';
import '../features/ai_companion/presentation/companion_sheet.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/password_recovery_page.dart';
import '../features/auth/presentation/register_page.dart';

class RantauApp extends StatelessWidget {
  const RantauApp({super.key, required this.summaryApi, required this.api});

  final FinanceSummaryApi summaryApi;
  final RantauApi api;

  @override
  Widget build(BuildContext context) {
    final setupApi = FinancialSetupApi(api);

    Future<bool> signIn(BuildContext context) async {
      if (api.signedIn) {
        return true;
      }

      final navigator = Navigator.of(context);
      late final MaterialPageRoute<bool> loginRoute;

      void showLogin() {
        if (!navigator.mounted) {
          return;
        }

        navigator.popUntil((route) => route == loginRoute);
      }

      void finishSignIn() {
        if (!navigator.mounted) {
          return;
        }

        navigator.popUntil((route) => route == loginRoute);
        navigator.pop(true);
      }

      loginRoute = MaterialPageRoute<bool>(
        builder: (_) => LoginPage(
          api: api,
          onAuthenticated: finishSignIn,
          onForgotPassword: () {
            navigator.push<void>(
              MaterialPageRoute<void>(
                builder: (_) => PasswordRecoveryPage(api: api),
              ),
            );
          },
          onRegister: () {
            navigator.push<void>(
              MaterialPageRoute<void>(
                builder: (_) => RegisterPage(
                  api: api,
                  onAuthenticated: finishSignIn,
                  onSignIn: showLogin,
                ),
              ),
            );
          },
        ),
      );

      final result = await navigator.push<bool>(loginRoute);

      return result == true && api.signedIn;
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
