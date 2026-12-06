import '../core/localization/app_language.dart';
import '../l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import '../core/network/rantau_api.dart';
import '../core/theme/app_theme.dart';
import '../features/dashboard/data/finance_summary_api.dart';
import 'finance_workspace.dart';
import '../features/profile/data/account_repository.dart';
import '../features/plans/data/reminder_repository.dart';

class RantauApp extends StatelessWidget {
  const RantauApp({
    super.key,
    required this.summaryApi,
    required this.api,
    this.reminders = const UnavailableReminderRepository(),
    this.initialIndex = 0,
    this.accountRepository,
  });
  final FinanceSummaryApi summaryApi;
  final RantauApi api;
  final ReminderRepository reminders;
  final int initialIndex;
  final AccountRepository? accountRepository;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppLanguage.instance,
    builder: (context, _) => MaterialApp(
      title: 'Rantau+',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: AppLanguage.instance.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: FinanceWorkspace(
        api: api,
        summaryApi: summaryApi,
        reminders: reminders,
        initialIndex: initialIndex,
        accountRepository: accountRepository,
      ),
    ),
  );
}
