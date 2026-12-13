import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/widgets/auth_widgets.dart';
import '../data/auth_api.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({
    super.key,
    required this.api,
    required this.name,
    required this.email,
    required this.password,
    required this.onAuthenticated,
    required this.onSignIn,
  });
  final RantauApi api;
  final String name;
  final String email;
  // Held only while this route is open; never written to disk.
  final String password;
  final VoidCallback onAuthenticated;
  final VoidCallback onSignIn;
  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  final _form = GlobalKey<FormState>();
  final _token = TextEditingController();
  bool _busy = false;
  bool _submitted = false;
  bool _verified = false;
  String? _error;
  String? _tokenError;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _token.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    if (_busy || _cooldown > 0 || _verified) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthApi(widget.api).resend(widget.email);
      if (!mounted) return;
      setState(() => _cooldown = 30);
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() => _cooldown--);
        if (_cooldown <= 0) timer.cancel();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr("Permintaan tautan verifikasi telah dikirim.")),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _submitted = true;
      _error = null;
      _tokenError = null;
    });
    if (!_verified && !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!_verified) {
        await AuthApi(widget.api).verify(
          token: AuthValidation.token(_token.text),
          name: widget.name,
          password: widget.password,
        );
        if (!mounted) return;
        setState(() => _verified = true);
      }
      await widget.api.login(widget.email, widget.password);
      if (!mounted) return;
      TextInput.finishAutofillContext(shouldSave: false);
      _token.clear();
      widget.onAuthenticated();
    } catch (error) {
      if (!mounted) return;
      if (error is ApiFailure && error.code == 'PASSWORD_POLICY') {
        Navigator.of(context).pop(error.message);
        return;
      }
      setState(() {
        _busy = false;
        if (error is ApiFailure && error.code == 'INVALID_TOKEN') {
          _tokenError = error.message;
        } else {
          _error = authErrorMessage(error);
        }
      });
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
              _verified ? tr("Email Terverifikasi") : tr("Periksa Emailmu"),
              _verified
                  ? tr(
                      "Akunmu aktif. Lanjutkan masuk untuk menyiapkan keuangan.",
                    )
                  : tr(
                      "Permintaan pendaftaran untuk {p0} telah diterima. Salin tautan verifikasi dari emailmu, lalu tempel di bawah.",
                      [widget.email],
                    ),
            ),
            const SizedBox(height: 24),
            RantauNotice(
              tr(
                "Periksa folder spam jika email belum terlihat. Jika sudah memiliki akun, pilih Masuk di bawah.",
              ),
            ),
            const SizedBox(height: 24),
            if (!_verified)
              RantauLabeledField(
                fieldKey: const Key('verification-token'),
                label: tr("Tautan atau token verifikasi"),
                controller: _token,
                hint: tr("Tempel tautan dari email"),
                enabled: !_busy,
                serverError: _tokenError,
                onChanged: (_) {
                  if (_tokenError != null) {
                    setState(() => _tokenError = null);
                  }
                },
                validator: (value) => AuthValidation.token(value ?? '').isEmpty
                    ? 'Masukkan tautan atau token verifikasi yang valid.'
                    : null,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              RantauNotice(_error!, error: true),
            ],
            const SizedBox(height: 32),
            AuthPrimaryButton(
              buttonKey: const Key('verification-submit'),
              label: _verified ? tr("Masuk") : tr("Verifikasi & Masuk"),
              busy: _busy,
              onPressed: _submit,
            ),
            if (!_verified)
              TextButton(
                onPressed: _busy || _cooldown > 0 ? null : _resend,
                child: Text(
                  _cooldown > 0
                      ? tr("Kirim ulang dalam {p0} detik", [_cooldown])
                      : tr("Kirim ulang tautan"),
                ),
              ),
            TextButton(
              onPressed: _busy ? null : widget.onSignIn,
              child: Text(tr("Sudah terverifikasi? Masuk")),
            ),
          ],
        ),
      ),
    );
  }
}
