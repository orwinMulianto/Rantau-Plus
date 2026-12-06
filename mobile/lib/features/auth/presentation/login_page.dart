import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/storage/secure_session_store.dart';
import 'package:rantau_plus/core/widgets/auth_widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.api,
    required this.onAuthenticated,
    required this.onForgotPassword,
    this.onRegister,
  });

  final RantauApi api;
  final VoidCallback onAuthenticated;
  final VoidCallback onForgotPassword;
  final VoidCallback? onRegister;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _remember = false;
  bool _busy = false;
  bool _submitted = false;
  String? _error;
  String? _credentialError;

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return tr("Email wajib diisi.");
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return tr("Masukkan alamat email yang valid.");
    }
    // An empty error marks the email border without duplicating the shared
    // credential message, which appears below the password field.
    return _credentialError == null ? null : '';
  }

  String? _validatePassword(String? value) {
    // Login must still accept passwords from existing accounts.
    return value == null || value.isEmpty
        ? tr("Kata sandi wajib diisi.")
        : _credentialError;
  }

  void _showError(String message, {bool credentials = false}) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = credentials ? null : message;
      _credentialError = credentials ? message : null;
    });
    if (credentials) _form.currentState?.validate();
  }

  void _clearError(String _) {
    final hadCredentialError = _credentialError != null;
    if (_error != null || hadCredentialError) {
      setState(() {
        _error = null;
        _credentialError = null;
      });
      if (hadCredentialError) _form.currentState?.validate();
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _submitted = true;
      _error = null;
      _credentialError = null;
    });
    if (!_form.currentState!.validate()) {
      if (_validateEmail(_email.text) != null) {
        _emailFocus.requestFocus();
      } else {
        _passwordFocus.requestFocus();
      }
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await widget.api.login(
        _email.text.trim(),
        _password.text,
        rememberMe: _remember,
      );
    } on ApiFailure catch (error) {
      _showError(error.message, credentials: error.statusCode == 401);
      return;
    } on SessionStorageFailure {
      _showError(tr("Sesi belum dapat disimpan dengan aman. Coba lagi."));
      return;
    } on TimeoutException {
      _showError(tr("Koneksi terlalu lama. Silakan coba lagi."));
      return;
    } on http.ClientException {
      _showError(tr("Tidak dapat terhubung. Periksa koneksi lalu coba lagi."));
      return;
    } catch (_) {
      _showError(tr("Belum berhasil masuk. Silakan coba lagi."));
      return;
    }
    if (!mounted) return;
    TextInput.finishAutofillContext(shouldSave: true);
    _password.clear();
    widget.onAuthenticated();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return AuthPageScaffold(
      busy: _busy,
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthHeading(
                tr("Selamat Datang Kembali"),
                tr("Masuk untuk melanjutkan rencana keuanganmu."),
              ),
              const SizedBox(height: 32),
              RantauLabeledField(
                fieldKey: const Key('login-email'),
                label: 'Email',
                controller: _email,
                focusNode: _emailFocus,
                enabled: !_busy,
                hint: tr('nama@email.com'),
                validator: _validateEmail,
                onChanged: _clearError,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: 24),
              RantauLabeledField(
                fieldKey: const Key('login-password'),
                label: tr("Kata Sandi"),
                controller: _password,
                focusNode: _passwordFocus,
                enabled: !_busy,
                hint: tr("Masukkan kata sandi"),
                password: true,
                validator: _validatePassword,
                onChanged: _clearError,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 4),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    child: CheckboxListTile(
                      key: const Key('login-remember'),
                      value: _remember,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      onChanged: _busy
                          ? null
                          : (value) => setState(() {
                              _remember = value ?? false;
                            }),
                      title: Text(
                        tr("Ingat saya"),
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            _password.clear();
                            _clearError('');
                            widget.onForgotPassword();
                          },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    child: Text(tr("Lupa Kata Sandi?")),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                RantauNotice(
                  _error!,
                  error: true,
                  key: const Key('login-error'),
                ),
              ],
              const SizedBox(height: 32),
              AuthPrimaryButton(
                buttonKey: const Key('login-submit'),
                label: tr("Masuk"),
                busy: _busy,
                onPressed: _submit,
              ),
              if (widget.onRegister != null) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _busy ? null : widget.onRegister,
                  child: Text(tr("Belum punya akun? Daftar")),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
