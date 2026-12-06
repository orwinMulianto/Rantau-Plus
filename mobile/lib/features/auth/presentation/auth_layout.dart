import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';

import '../../../core/network/rantau_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand.dart';

/// Kerangka layar auth: tombol kembali, logo, judul, dan isi form.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              children: [
                Row(
                  children: [
                    if (canPop)
                      IconButton(
                        tooltip: tr("Kembali"),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.krimSarang,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                      ),
                    const Spacer(),
                    const RantauLogo(),
                  ],
                ),
                const SizedBox(height: 40),
                Text(title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pesan di bawah form. Merah untuk error, hijau tua untuk info.
class AuthMessage extends StatelessWidget {
  const AuthMessage(this.text, {super.key, this.isError = true});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: TextStyle(color: isError ? scheme.error : scheme.primary),
        ),
      ),
    );
  }
}

class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        child: Text(busy ? tr("Memproses…") : label),
      ),
    );
  }
}

/// Menjalankan aksi form: validasi, status sibuk, dan pesan error.
mixin AuthFormState<T extends StatefulWidget> on State<T> {
  final formKey = GlobalKey<FormState>();
  bool busy = false;
  String? error;
  String? notice;

  Future<void> submit(
    Future<void> Function() action, {
    bool validate = true,
  }) async {
    if (busy) return;
    if (validate && !formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await action();
    } catch (failure) {
      if (mounted) setState(() => error = describeError(failure));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

abstract final class AuthValidators {
  static String? email(String? value) {
    final email = (value ?? '').trim();
    final at = email.indexOf('@');
    return at > 0 && at < email.length - 1 && !email.contains(' ')
        ? null
        : tr("Masukkan email yang valid.");
  }

  static String? required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;

  /// Sama dengan kebijakan backend: 15–128 karakter.
  static String? newPassword(String? value) {
    final length = (value ?? '').runes.length;
    if (length < 15) return tr("Kata sandi minimal 15 karakter.");
    if (length > 128) return tr("Kata sandi maksimal 128 karakter.");
    return null;
  }

  static FormFieldValidator<String> confirm(TextEditingController password) =>
      (value) =>
          value == password.text ? null : tr("Konfirmasi kata sandi berbeda.");
}
