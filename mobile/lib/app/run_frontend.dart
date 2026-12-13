import '../core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/core/config/app_config.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/storage/secure_session_store.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary_api.dart';
import 'package:rantau_plus/features/plans/data/local_reminder_notifications.dart';
import 'package:rantau_plus/features/plans/data/reminder_notifications.dart';
import 'auth_frontend_app.dart';

Future<void> runRantauFrontend() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLanguage.instance.initialize();
  try {
    ReminderAlerts.current = await LocalReminderNotifications.initialize();
  } catch (_) {
    // Tanpa notifikasi perangkat, pengingat tetap tampil di tab Rencana.
  }
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  runApp(const _FrontendBootstrap());
}

class _FrontendBootstrap extends StatefulWidget {
  const _FrontendBootstrap();
  @override
  State<_FrontendBootstrap> createState() => _FrontendBootstrapState();
}

class _FrontendBootstrapState extends State<_FrontendBootstrap> {
  late final http.Client _client;
  late final RantauApi _api;
  late final FinanceSummaryApi _summary;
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
    _summary = FinanceSummaryApi(client: _client, baseUrl: baseUrl);
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AuthFrontendApp(api: _api, summaryApi: _summary);
}
