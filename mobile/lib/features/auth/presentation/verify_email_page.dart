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
  final _code = TextEditingController();
  bool _busy = false;
  bool _submitted = false;
  bool _verified = false;
  String? _error;
  String? _codeError;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr("Kode baru telah dikirim."))));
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
      _codeError = null;
    });
    if (!_verified && !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!_verified) {
        await AuthApi(widget.api).verify(
          email: widget.email,
          code: _code.text,
          name: widget.name,
          password: widget.password,
        );
        if (!mounted) return;
        setState(() => _verified = true);
      }
      await widget.api.login(widget.email, widget.password);
      if (!mounted) return;
      TextInput.finishAutofillContext(shouldSave: false);
      _code.clear();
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
          _codeError = error.message;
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
                      "Kami mengirim kode 6 digit ke {p0}. Masukkan kode itu di bawah. Kode berlaku 15 menit.",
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
                fieldKey: const Key('verification-code'),
                label: tr("Kode verifikasi"),
                controller: _code,
                hint: tr("6 digit dari email"),
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: authCodeFormatters,
                enabled: !_busy,
                serverError: _codeError,
                onChanged: (_) {
                  if (_codeError != null) {
                    setState(() => _codeError = null);
                  }
                },
                validator: AuthValidation.codeError,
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
                      : tr("Kirim ulang kode"),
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
