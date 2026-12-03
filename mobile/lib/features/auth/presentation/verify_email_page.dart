import 'package:flutter/material.dart';

import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/labeled_field.dart';
import '../data/auth_api.dart';
import 'auth_layout.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({
    super.key,
    required this.api,
    required this.authApi,
    required this.email,
    required this.name,
    required this.password,
  });

  final RantauApi api;
  final AuthApi authApi;
  final String email;
  final String name;
  final String password;

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> with AuthFormState {
  final _token = TextEditingController();

  /// Token hanya berlaku sekali. Jika login gagal setelah verifikasi,
  /// percobaan berikutnya cukup mengulang login.
  bool _verified = false;

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  Future<void> _verify() => submit(() async {
    if (!_verified) {
      await widget.authApi.verifyEmail(
        token: _token.text.trim(),
        name: widget.name,
        password: widget.password,
      );
      _verified = true;
    }
    await widget.api.login(widget.email, widget.password, remember: true);
  }, validate: !_verified);

  Future<void> _resend() => submit(() async {
    await widget.authApi.resendVerification(widget.email);
    if (mounted) {
      setState(
        () => notice = 'Token baru dikirim. Cek kotak masuk atau folder spam.',
      );
    }
  }, validate: false);

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Verifikasi email',
      subtitle:
          'Kami mengirim token verifikasi ke ${widget.email}. '
          'Salin token dari email, lalu tempel di sini.',
      children: [
        Form(
          key: formKey,
          child: LabeledField(
            label: 'Token verifikasi',
            child: TextFormField(
              controller: _token,
              enabled: !busy && !_verified,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _verify(),
              validator: (value) =>
                  AuthValidators.required(value, 'Masukkan token verifikasi.'),
            ),
          ),
        ),
        if (error != null) AuthMessage(error!),
        if (notice != null) AuthMessage(notice!, isError: false),
        SubmitButton(
          label: _verified ? 'Coba masuk lagi' : 'Verifikasi dan masuk',
          busy: busy,
          onPressed: _verify,
        ),
        if (!_verified)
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
