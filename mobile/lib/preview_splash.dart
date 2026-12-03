import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'package:rantau_plus/app/rantau_app.dart';
import 'package:rantau_plus/core/config/app_config.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/storage/secure_session_store.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/features/auth/presentation/login_page.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary_api.dart';
import 'package:rantau_plus/features/onboarding/presentation/onboarding_flow.dart';
import 'package:rantau_plus/features/onboarding/presentation/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const _AuthPreview());
}

class _AuthPreview extends StatefulWidget {
  const _AuthPreview();

  @override
  State<_AuthPreview> createState() => _AuthPreviewState();
}

class _AuthPreviewState extends State<_AuthPreview> {
  late final http.Client _client;
  late final RantauApi _api;
  late final FinanceSummaryApi _summaryApi;
  bool _restoring = true;
  bool _authenticated = false;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    _client = http.Client();
    final baseUrl = AppConfig.apiBaseUrl;
    _api = RantauApi(
      client: _client,
      baseUrl: baseUrl,
      sessionStore: SecureSessionStore(baseUrl: baseUrl),
    );
    _summaryApi = FinanceSummaryApi(client: _client, baseUrl: baseUrl);
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    setState(() {
      _restoring = true;
      _restoreError = null;
    });
    try {
      final restored = await _api.restoreSession();
      if (!mounted) return;
      setState(() {
        _authenticated = restored;
        _restoring = false;
      });
    } on SessionStorageFailure {
      _showRestoreError('Sesi belum dapat dibaca dari penyimpanan aman.');
    } on TimeoutException {
      _showRestoreError('Koneksi terlalu lama. Periksa koneksi lalu coba lagi.');
    } on http.ClientException {
      _showRestoreError('Tidak dapat terhubung. Periksa koneksi lalu coba lagi.');
    } on ApiFailure catch (error) {
      _showRestoreError(error.message);
    } catch (_) {
      _showRestoreError('Sesi belum dapat dipulihkan. Silakan coba lagi.');
    }
  }

  void _showRestoreError(String message) {
    if (!mounted) return;
    setState(() {
      _restoring = false;
      _restoreError = message;
    });
  }

  Future<void> _useAnotherAccount() async {
    setState(() {
      _restoring = true;
      _restoreError = null;
    });
    try {
      await _api.clearSession();
      if (!mounted) return;
      setState(() {
        _authenticated = false;
        _restoring = false;
      });
    } catch (_) {
      _showRestoreError('Sesi belum dapat dihapus. Silakan coba lagi.');
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_authenticated) {
      return RantauApp(
        key: const ValueKey('authenticated-app'),
        summaryApi: _summaryApi,
        api: _api,
      );
    }
    return MaterialApp(
      key: const ValueKey('auth-preview'),
      title: 'Rantau+',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Builder(
        builder: (context) {
          if (_restoring) return const SplashPage();
          final message = _restoreError;
          if (message != null) {
            return Scaffold(
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(message, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _restoreSession,
                          child: const Text('Coba lagi'),
                        ),
                        TextButton(
                          onPressed: _useAnotherAccount,
                          child: const Text('Masuk dengan akun lain'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          void showPending(String page) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('$page belum tersedia.')),
            );
          }

          return OnboardingFlow(
            onGetStarted: () => showPending('Pendaftaran akun'),
            onSignIn: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (loginContext) => LoginPage(
                    api: _api,
                    onAuthenticated: () {
                      setState(() => _authenticated = true);
                    },
                    onForgotPassword: () {
                      ScaffoldMessenger.of(loginContext).showSnackBar(
                        const SnackBar(
                          content: Text('Pemulihan kata sandi belum tersedia.'),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
