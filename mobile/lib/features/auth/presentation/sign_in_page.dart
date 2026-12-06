import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';

import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/labeled_field.dart';
import '../data/auth_api.dart';
import 'auth_layout.dart';
import 'forgot_password_page.dart';
import 'register_page.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({
    super.key,
    required this.api,
    required this.authApi,
    this.onDemo,
  });

  final RantauApi api;
  final AuthApi authApi;
  final VoidCallback? onDemo;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> with AuthFormState {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // Setelah berhasil, gerbang sesi di RantauApp berpindah ke Beranda.
  Future<void> _signIn() => submit(
    () => widget.api.login(
      _email.text.trim(),
      _password.text,
      remember: _remember,
    ),
  );

  void _open(Widget page) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (context) => page));

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final theme = Theme.of(context);
    return AuthLayout(
      title: tr("Selamat datang kembali"),
      subtitle: tr("Masuk untuk melanjutkan rencana keuanganmu."),
      children: [
        Form(
          key: formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: 'Email',
                  child: TextFormField(
                    controller: _email,
                    enabled: !busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    validator: AuthValidators.email,
                  ),
                ),
                const SizedBox(height: 20),
                LabeledField(
                  label: tr("Kata sandi"),
                  child: PasswordField(
                    controller: _password,
                    enabled: !busy,
                    onSubmitted: _signIn,
                    validator: (value) =>
                        AuthValidators.required(value, 'Masukkan kata sandi.'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: CheckboxListTile(
                value: _remember,
                onChanged: busy
                    ? null
                    : (value) => setState(() => _remember = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(tr("Ingat saya")),
              ),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => _open(ForgotPasswordPage(authApi: widget.authApi)),
              child: Text(tr("Lupa kata sandi?")),
            ),
          ],
        ),
        if (error != null) AuthMessage(error!),
        SubmitButton(label: tr("Masuk"), busy: busy, onPressed: _signIn),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(tr("Belum punya akun?"), style: theme.textTheme.bodyMedium),
            TextButton(
              onPressed: busy
                  ? null
                  : () => _open(
                      RegisterPage(api: widget.api, authApi: widget.authApi),
                    ),
              child: Text(tr("Daftar")),
            ),
          ],
        ),
        if (widget.onDemo != null)
          Center(
            child: TextButton(
              onPressed: busy ? null : widget.onDemo,
              child: Text(tr("Lihat demo")),
            ),
          ),
      ],
    );
  }
}
