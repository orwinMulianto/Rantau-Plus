import 'package:flutter/material.dart';

import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/labeled_field.dart';
import '../data/auth_api.dart';
import 'auth_layout.dart';
import 'verify_email_page.dart';

/// Form daftar satu layar. Backend memakai dua langkah, jadi nama dan kata
/// sandi hanya dipegang di memori sampai email diverifikasi.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.api, required this.authApi});

  final RantauApi api;
  final AuthApi authApi;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> with AuthFormState {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() => submit(() async {
    final email = _email.text.trim();
    await widget.authApi.register(email);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => VerifyEmailPage(
          api: widget.api,
          authApi: widget.authApi,
          email: email,
          name: _name.text.trim(),
          password: _password.text,
        ),
      ),
    );
  });

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Buat akun',
      subtitle: 'Mulai atur keuangan rantaumu bersama Rantau+.',
      children: [
        Form(
          key: formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: 'Nama',
                  child: TextFormField(
                    controller: _name,
                    enabled: !busy,
                    autofillHints: const [AutofillHints.name],
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    buildCounter: _noCounter,
                    validator: (value) =>
                        AuthValidators.required(value, 'Masukkan nama.'),
                  ),
                ),
                const SizedBox(height: 20),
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
                  label: 'Kata sandi',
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
                  label: 'Konfirmasi kata sandi',
                  child: PasswordField(
                    controller: _confirm,
                    enabled: !busy,
                    newPassword: true,
                    onSubmitted: _register,
                    validator: AuthValidators.confirm(_password),
                  ),
                ),
                const SizedBox(height: 8),
                FormField<bool>(
                  initialValue: false,
                  validator: (value) => value == true
                      ? null
                      : 'Setujui syarat dan ketentuan untuk melanjutkan.',
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CheckboxListTile(
                        value: field.value,
                        onChanged: busy ? null : field.didChange,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text(
                          'Saya menyetujui syarat dan ketentuan serta '
                          'kebijakan privasi Rantau+.',
                        ),
                      ),
                      if (field.errorText != null)
                        Text(
                          field.errorText!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (error != null) AuthMessage(error!),
        SubmitButton(label: 'Daftar', busy: busy, onPressed: _register),
      ],
    );
  }
}

Widget? _noCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) => null;
