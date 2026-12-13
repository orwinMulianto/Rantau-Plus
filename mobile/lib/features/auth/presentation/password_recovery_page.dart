import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/widgets/auth_widgets.dart';
import '../data/auth_api.dart';

class PasswordRecoveryPage extends StatefulWidget {
  const PasswordRecoveryPage({super.key, required this.api});
  final RantauApi api;
  @override
  State<PasswordRecoveryPage> createState() => _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends State<PasswordRecoveryPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  bool _submitted = false;
  String? _error;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await AuthApi(widget.api).forgot(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return AuthPageScaffold(
      busy: _busy,
      child: Form(
        key: _form,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHeading(
              tr("Lupa Kata Sandi?"),
              tr(
                "Masukkan email akunmu. Kami akan mengirim instruksi untuk mengatur ulang kata sandi.",
              ),
            ),
            const SizedBox(height: 32),
            RantauLabeledField(
              fieldKey: const Key('forgot-email'),
              label: 'Email',
              controller: _email,
              hint: tr('nama@email.com'),
              enabled: !_busy && !_sent,
              keyboardType: TextInputType.emailAddress,
              validator: AuthValidation.email,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            if (_sent) ...[
              const SizedBox(height: 24),
              RantauNotice(
                tr(
                  "Jika alamat ini terdaftar, instruksi pemulihan akan dikirim. Periksa kotak masuk dan folder spam.",
                ),
                title: tr("Periksa emailmu"),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              RantauNotice(_error!, error: true),
            ],
            const SizedBox(height: 32),
            AuthPrimaryButton(
              label: _sent ? tr("Saya Punya Tautan Pemulihan") : tr("Kirim"),
              busy: _busy,
              onPressed: !_sent
                  ? _submit
                  : () {
                      Navigator.of(context).pushReplacement<void, void>(
                        MaterialPageRoute(
                          builder: (_) => ResetPasswordPage(api: widget.api),
                        ),
                      );
                    },
            ),
            if (_sent)
              TextButton(
                onPressed: () => setState(() {
                  _sent = false;
                  _submitted = false;
                }),
                child: Text(tr("Gunakan email lain")),
              ),
          ],
        ),
      ),
    );
  }
}

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, required this.api});
  final RantauApi api;
  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _token = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _submitted = false;
  bool _done = false;
  bool _resetCompleted = false;
  String? _error;
  String? _tokenError;
  String? _passwordError;
  @override
  void dispose() {
    _token.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _submitted = true;
      _error = null;
      _tokenError = null;
      _passwordError = null;
    });
    if (!_resetCompleted && !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!_resetCompleted) {
        await AuthApi(
          widget.api,
        ).reset(AuthValidation.token(_token.text), _password.text);
        _resetCompleted = true;
      }
      await widget.api.clearSession();
      if (!mounted) return;
      _password.clear();
      _confirm.clear();
      _token.clear();
      setState(() => _done = true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (error is ApiFailure && error.code == 'INVALID_TOKEN') {
          _tokenError = error.message;
        } else if (error is ApiFailure && error.code == 'PASSWORD_POLICY') {
          _passwordError = error.message;
        } else {
          _error = authErrorMessage(error);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return AuthPageScaffold(
      busy: _busy,
      child: _done
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthHeading(
                  tr("Kata Sandi Diperbarui"),
                  tr("Gunakan kata sandi baru untuk masuk kembali."),
                ),
                const SizedBox(height: 32),
                AuthPrimaryButton(
                  label: tr("Kembali ke Login"),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            )
          : Form(
              key: _form,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthHeading(
                    tr("Ganti Kata Sandi Baru"),
                    tr("Tempel tautan dari email, lalu buat kata sandi baru."),
                  ),
                  const SizedBox(height: 32),
                  RantauLabeledField(
                    fieldKey: const Key('reset-token'),
                    label: tr("Tautan atau token pemulihan"),
                    controller: _token,
                    enabled: !_busy && !_resetCompleted,
                    hint: tr("Tempel tautan dari email"),
                    serverError: _tokenError,
                    onChanged: (_) => setState(() => _tokenError = null),
                    validator: (value) =>
                        AuthValidation.token(value ?? '').isEmpty
                        ? 'Masukkan tautan atau token pemulihan yang valid.'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  RantauLabeledField(
                    fieldKey: const Key('reset-password'),
                    label: tr("Kata Sandi Baru"),
                    controller: _password,
                    password: true,
                    enabled: !_busy && !_resetCompleted,
                    hint: tr("Minimal 15 karakter"),
                    helperText: AuthValidation.passwordRules,
                    serverError: _passwordError,
                    validator: AuthValidation.password,
                    onChanged: (_) {
                      setState(() => _passwordError = null);
                      if (_submitted) _form.currentState?.validate();
                    },
                  ),
                  const SizedBox(height: 20),
                  RantauLabeledField(
                    fieldKey: const Key('reset-confirm'),
                    label: tr("Konfirmasi Kata Sandi"),
                    controller: _confirm,
                    enabled: !_busy && !_resetCompleted,
                    password: true,
                    textInputAction: TextInputAction.done,
                    validator: (value) => (value ?? '').isEmpty
                        ? 'Konfirmasi kata sandi wajib diisi.'
                        : value != _password.text
                        ? 'Kata sandi belum sama.'
                        : null,
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    RantauNotice(_error!, error: true),
                  ],
                  const SizedBox(height: 32),
                  AuthPrimaryButton(
                    label: _resetCompleted
                        ? tr("Selesaikan")
                        : tr("Simpan Kata Sandi"),
                    busy: _busy,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
    );
  }
}
