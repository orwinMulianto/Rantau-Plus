import 'package:flutter/material.dart';

import '../../../core/widgets/labeled_field.dart';
import '../data/auth_api.dart';
import 'auth_layout.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, required this.authApi});

  final AuthApi authApi;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage>
    with AuthFormState {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() => submit(() async {
    final email = _email.text.trim();
    await widget.authApi.forgotPassword(email);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            ResetPasswordPage(authApi: widget.authApi, email: email),
      ),
    );
  });

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Lupa kata sandi',
      subtitle: 'Masukkan email akunmu. Kami akan mengirim token reset.',
      children: [
        Form(
          key: formKey,
          child: LabeledField(
            label: 'Email',
            child: TextFormField(
              controller: _email,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _send(),
              validator: AuthValidators.email,
            ),
          ),
        ),
        if (error != null) AuthMessage(error!),
        SubmitButton(label: 'Kirim token reset', busy: busy, onPressed: _send),
      ],
    );
  }
}

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({
    super.key,
    required this.authApi,
    required this.email,
  });

  final AuthApi authApi;
  final String email;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage>
    with AuthFormState {
  final _token = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _token.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _reset() => submit(() async {
    await widget.authApi.resetPassword(
      token: _token.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Kata sandi diperbarui. Masuk dengan kata sandi baru.'),
      ),
    );
  });

  Future<void> _resend() => submit(() async {
    await widget.authApi.forgotPassword(widget.email);
    if (mounted) setState(() => notice = 'Token baru dikirim.');
  }, validate: false);

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Buat kata sandi baru',
      subtitle:
          'Jika ${widget.email} terdaftar, token reset sudah dikirim ke email '
          'itu. Token berlaku 30 menit.',
      children: [
        Form(
          key: formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: 'Token reset',
                  child: TextFormField(
                    controller: _token,
                    enabled: !busy,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    validator: (value) =>
                        AuthValidators.required(value, 'Masukkan token reset.'),
                  ),
                ),
                const SizedBox(height: 20),
                LabeledField(
                  label: 'Kata sandi baru',
                  child: PasswordField(
                    controller: _password,
                    enabled: !busy,
                    newPassword: true,
                    helperText: 'Minimal 15 karakter',
                    validator: AuthValidators.newPassword,
                  ),
                ),
                const SizedBox(height: 20),
                LabeledField(
                  label: 'Konfirmasi kata sandi baru',
                  child: PasswordField(
                    controller: _confirm,
                    enabled: !busy,
                    newPassword: true,
                    onSubmitted: _reset,
                    validator: AuthValidators.confirm(_password),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (error != null) AuthMessage(error!),
        if (notice != null) AuthMessage(notice!, isError: false),
        SubmitButton(
          label: 'Simpan kata sandi baru',
          busy: busy,
          onPressed: _reset,
        ),
        Center(
          child: TextButton(
            onPressed: busy ? null : _resend,
            child: const Text('Kirim ulang token'),
          ),
        ),
      ],
    );
  }
}
