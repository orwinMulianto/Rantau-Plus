import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/widgets/auth_widgets.dart';
import '../data/auth_api.dart';
import 'verify_email_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.api,
    this.authApi,
    this.onAuthenticated,
    this.onSignIn,
  });

  final RantauApi api;
  final AuthApi? authApi;
  final VoidCallback? onAuthenticated;
  final VoidCallback? onSignIn;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _passwordFocus = FocusNode();
  String? _serverPasswordError;
  bool _busy = false;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _returnToRoot() {
    Navigator.of(context).popUntil((route) => route.isFirst);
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
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    try {
      await (widget.authApi ?? AuthApi(widget.api)).register(email);
      if (!mounted) return;
      TextInput.finishAutofillContext(shouldSave: false);
      final passwordError = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => VerifyEmailPage(
            api: widget.api,
            name: name,
            email: email,
            password: password,
            onAuthenticated: widget.onAuthenticated ?? _returnToRoot,
            onSignIn: widget.onSignIn ?? _returnToRoot,
          ),
        ),
      );
      if (mounted) {
        setState(() {
          _busy = false;
          _serverPasswordError = passwordError;
        });
        if (passwordError != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _passwordFocus.requestFocus();
          });
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = authErrorMessage(error);
      });
    }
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
                tr("Buat Akunmu!"),
                tr("Mulai perjalanan keuanganmu dengan akun baru."),
              ),
              const SizedBox(height: 32),
              RantauLabeledField(
                fieldKey: const Key('register-name'),
                label: tr("Nama Lengkap"),
                controller: _name,
                enabled: !_busy,
                validator: AuthValidation.name,
                hint: tr("Nama lengkapmu"),
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: 20),
              RantauLabeledField(
                fieldKey: const Key('register-email'),
                label: 'Email',
                controller: _email,
                enabled: !_busy,
                validator: AuthValidation.email,
                hint: tr('nama@email.com'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 20),
              RantauLabeledField(
                fieldKey: const Key('register-password'),
                label: tr("Kata Sandi"),
                controller: _password,
                enabled: !_busy,
                focusNode: _passwordFocus,
                serverError: _serverPasswordError,
                validator: AuthValidation.password,
                password: true,
                hint: tr("Minimal 15 karakter"),
                helperText: AuthValidation.passwordRules,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) {
                  if (_serverPasswordError != null) {
                    setState(() => _serverPasswordError = null);
                  }
                  if (_submitted) _form.currentState?.validate();
                },
              ),
              const SizedBox(height: 20),
              RantauLabeledField(
                fieldKey: const Key('register-confirm'),
                label: tr("Konfirmasi Kata Sandi"),
                controller: _confirm,
                enabled: !_busy,
                password: true,
                hint: tr("Ulangi kata sandi"),
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) => (value ?? '').isEmpty
                    ? 'Konfirmasi kata sandi wajib diisi.'
                    : value != _password.text
                    ? 'Kata sandi belum sama.'
                    : null,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              FormField<bool>(
                initialValue: false,
                validator: (value) => value == true
                    ? null
                    : 'Persetujuan diperlukan untuk melanjutkan.',
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CheckboxListTile(
                      key: const Key('register-consent'),
                      value: field.value ?? false,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: _busy ? null : field.didChange,
                      title: Text(
                        tr(
                          "Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi.",
                        ),
                        style: TextStyle(fontSize: 12, height: 1.5),
                      ),
                    ),
                    AnimatedSize(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      alignment: Alignment.topCenter,
                      child: field.hasError
                          ? Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF4D5A),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  localizeError(field.errorText!),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                RantauNotice(_error!, error: true),
              ],
              const SizedBox(height: 32),
              AuthPrimaryButton(
                buttonKey: const Key('register-submit'),
                label: tr("Daftar"),
                busy: _busy,
                onPressed: _submit,
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _busy ? null : (widget.onSignIn ?? _returnToRoot),
                child: Text(tr("Sudah punya akun? Masuk")),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
