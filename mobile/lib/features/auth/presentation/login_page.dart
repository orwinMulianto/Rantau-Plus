import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;

import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/storage/secure_session_store.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/core/widgets/rantau_pressable_button.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.api,
    required this.onAuthenticated,
    required this.onForgotPassword,
  });

  final RantauApi api;
  final VoidCallback onAuthenticated;
  final VoidCallback onForgotPassword;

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
  bool _obscure = true;
  bool _busy = false;
  bool _submitted = false;
  String? _error;

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Email wajib diisi.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Masukkan alamat email yang valid.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    // Login must still accept passwords from existing accounts.
    return value == null || value.isEmpty ? 'Kata sandi wajib diisi.' : null;
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  void _clearError(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _submitted = true;
      _error = null;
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
      _showError(error.message);
      return;
    } on SessionStorageFailure {
      _showError('Sesi belum dapat disimpan dengan aman. Coba lagi.');
      return;
    } on TimeoutException {
      _showError('Koneksi terlalu lama. Silakan coba lagi.');
      return;
    } on http.ClientException {
      _showError('Tidak dapat terhubung. Periksa koneksi lalu coba lagi.');
      return;
    } catch (_) {
      _showError('Belum berhasil masuk. Silakan coba lagi.');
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
    final theme = Theme.of(context);
    final inputStyle = theme.textTheme.bodyMedium?.copyWith(
      fontSize: 14,
      height: 1.4,
    );
    final labelStyle = theme.textTheme.titleMedium?.copyWith(
      color: AppColors.primary,
    );

    return PopScope<Object?>(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 354),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Kembali',
                            iconSize: 41,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).maybePop(),
                            icon: SvgPicture.asset(
                              'assets/branding/auth_back.svg',
                              width: 41,
                              height: 41,
                              excludeFromSemantics: true,
                            ),
                          ),
                          SvgPicture.asset(
                            'assets/branding/auth_wordmark.svg',
                            width: 120,
                            height: 34,
                            semanticsLabel: 'Rantau+',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 57),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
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
                              Text(
                                'Selamat Datang Kembali',
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Masuk untuk melanjutkan rencana keuanganmu.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 20 / 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 32),
                              Text('Email', style: labelStyle),
                              const SizedBox(height: 8),
                              Semantics(
                                label: 'Email',
                                child: TextFormField(
                                  key: const Key('login-email'),
                                  controller: _email,
                                  focusNode: _emailFocus,
                                  enabled: !_busy,
                                  style: inputStyle,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  validator: _validateEmail,
                                  onChanged: _clearError,
                                  onFieldSubmitted: (_) =>
                                      _passwordFocus.requestFocus(),
                                  decoration: const InputDecoration(
                                    hintText: 'nama@email.com',
                                    constraints: BoxConstraints(minHeight: 48),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text('Kata Sandi', style: labelStyle),
                              const SizedBox(height: 8),
                              Semantics(
                                label: 'Kata sandi',
                                child: TextFormField(
                                  key: const Key('login-password'),
                                  controller: _password,
                                  focusNode: _passwordFocus,
                                  enabled: !_busy,
                                  obscureText: _obscure,
                                  style: inputStyle,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  validator: _validatePassword,
                                  onChanged: _clearError,
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan kata sandi',
                                    constraints:
                                        const BoxConstraints(minHeight: 48),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                    suffixIcon: IconButton(
                                      tooltip: _obscure
                                          ? 'Tampilkan kata sandi'
                                          : 'Sembunyikan kata sandi',
                                      onPressed: _busy
                                          ? null
                                          : () => setState(() {
                                              _obscure = !_obscure;
                                            }),
                                      icon: _obscure
                                          ? SvgPicture.asset(
                                              'assets/branding/auth_eye_closed.svg',
                                              width: 15,
                                              height: 15,
                                              excludeFromSemantics: true,
                                            )
                                          : const Icon(
                                              Icons.visibility_outlined,
                                              size: 20,
                                              color: AppColors.textSecondary,
                                            ),
                                    ),
                                  ),
                                ),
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
                                      onChanged: _busy
                                          ? null
                                          : (value) => setState(() {
                                              _remember = value ?? false;
                                            }),
                                      contentPadding: EdgeInsets.zero,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      dense: true,
                                      visualDensity: VisualDensity.standard,
                                      title: const Text(
                                        'Ingat saya',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : widget.onForgotPassword,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 12,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                    child: const Text('Lupa Kata Sandi?'),
                                  ),
                                ],
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 8),
                                Semantics(
                                  liveRegion: true,
                                  child: Container(
                                    key: const Key('login-error'),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.errorContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _error!,
                                      style: TextStyle(
                                        color:
                                            theme.colorScheme.onErrorContainer,
                                        fontSize: 13,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 32),
                              RantauPressableButton(
                                shadowColor: AppColors.accent,
                                builder: (states) => FilledButton(
                                  key: const Key('login-submit'),
                                  statesController: states,
                                  onPressed: _busy ? null : _submit,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 48),
                                    foregroundColor: const Color(0xFFFFF7EF),
                                    textStyle: const TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  child: _busy
                                      ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            const Text('Sedang masuk…'),
                                          ],
                                        )
                                      : const Text('Masuk'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
