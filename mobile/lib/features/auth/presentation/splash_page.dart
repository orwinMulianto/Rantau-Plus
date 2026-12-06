import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/brand.dart';

/// Tampil saat sesi dipulihkan. Dengan [error], menawarkan coba lagi.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key, this.error, this.onRetry, this.onSignIn});

  final String? error;
  final VoidCallback? onRetry;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const RantauMascot(width: 140),
                const SizedBox(height: 24),
                const RantauLogo(height: 44),
                const SizedBox(height: 32),
                if (error == null)
                  CircularProgressIndicator(semanticsLabel: tr("Memuat sesi"))
                else ...[
                  Text(localizeError(error!), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: onRetry,
                    child: Text(tr("Coba lagi")),
                  ),
                  TextButton(
                    onPressed: onSignIn,
                    child: Text(tr("Masuk dengan akun lain")),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
