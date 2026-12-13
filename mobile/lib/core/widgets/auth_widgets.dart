import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;

import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/storage/secure_session_store.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'rantau_pressable_button.dart';
import 'rantau_text_form_field.dart';

String authErrorMessage(Object error) {
  if (error is ApiFailure) return rememberApiError(error.code, error.message);
  if (error is SessionStorageFailure) {
    return tr("Penyimpanan sesi belum dapat diakses. Silakan coba lagi.");
  }
  if (error is TimeoutException) {
    return tr("Koneksi terlalu lama. Silakan coba lagi.");
  }
  if (error is http.ClientException) {
    return tr("Tidak dapat terhubung. Periksa koneksi lalu coba lagi.");
  }
  return tr("Permintaan belum berhasil. Silakan coba lagi.");
}

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, this.onBack, this.enabled = true});
  final VoidCallback? onBack;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            tooltip: tr("Kembali"),
            iconSize: 41,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: !enabled
                ? null
                : onBack ?? () => Navigator.of(context).maybePop(),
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
    );
  }
}

class AuthPageScaffold extends StatelessWidget {
  const AuthPageScaffold({
    super.key,
    required this.child,
    this.busy = false,
    this.onBack,
    this.headerGap = 57,
  });
  final Widget child;
  final bool busy;
  final VoidCallback? onBack;
  final double headerGap;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PopScope<Object?>(
      canPop: !busy,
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
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthHeader(onBack: onBack, enabled: !busy),
                    SizedBox(height: headerGap),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: child,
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

class AuthHeading extends StatelessWidget {
  const AuthHeading(this.title, this.subtitle, {super.key});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            height: 20 / 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.buttonKey,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final Key? buttonKey;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return RantauPressableButton(
      shadowColor: AppColors.accent,
      builder: (states) => FilledButton(
        key: buttonKey,
        statesController: states,
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: const Color(0xFFFFF7EF),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: busy
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(child: Text(tr("Memproses…"))),
                ],
              )
            : Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

class RantauNotice extends StatelessWidget {
  const RantauNotice(this.message, {super.key, this.title, this.error = false});
  final String message;
  final String? title;
  final bool error;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Semantics(
      liveRegion: error,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: error ? const Color(0xFFFFB5B8) : AppColors.lightBlue,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: error ? const Color(0xFF7D1F25) : AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              error ? localizeError(message) : message,
              style: TextStyle(
                fontSize: 12,
                height: 1.65,
                color: error
                    ? const Color(0xFF7D1F25)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RantauLabeledField extends StatefulWidget {
  const RantauLabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.enabled = true,
    this.password = false,
    this.keyboardType,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.fieldKey,
    this.serverError,
    this.focusNode,
    this.readOnly = false,
    this.onTap,
    this.inputFormatters,
    this.prefixText,
    this.helperText,
    this.showLabel = true,
    this.suffixIcon,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
  });
  final String label;
  final String? hint;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final bool enabled;
  final bool password;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Key? fieldKey;
  final FocusNode? focusNode;
  final String? serverError;
  final bool readOnly;
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;
  final String? helperText;
  final Widget? suffixIcon;
  final bool showLabel;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;

  @override
  State<RantauLabeledField> createState() => _RantauLabeledFieldState();
}

class _RantauLabeledFieldState extends State<RantauLabeledField> {
  FocusNode? _ownedFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());
  bool _obscure = true;
  @override
  void dispose() {
    _ownedFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showLabel) ...[
          Text(
            widget.label,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 8),
        ],
        Semantics(
          label: widget.label,
          child: RantauTextFormField(
            key: widget.fieldKey,
            controller: widget.controller,
            focusNode: _focus,
            validator: widget.validator,
            forceErrorText: widget.serverError,
            enabled: widget.enabled,
            keyboardType: widget.keyboardType,
            autofillHints: widget.autofillHints,
            obscureText: widget.password && _obscure,
            autocorrect: false,
            enableSuggestions: false,
            readOnly: widget.readOnly,
            onTap: widget.onTap,
            inputFormatters: widget.inputFormatters,
            textCapitalization: widget.textCapitalization,
            textInputAction: widget.textInputAction,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted ?? (_) => _focus.nextFocus(),
            style: const TextStyle(fontSize: 14, height: 1.4),
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixText: widget.prefixText,
              constraints: const BoxConstraints(minHeight: 48),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
              suffixIcon:
                  widget.suffixIcon ??
                  (widget.password
                      ? IconButton(
                          tooltip: _obscure
                              ? tr("Tampilkan kata sandi")
                              : tr("Sembunyikan kata sandi"),
                          onPressed: !widget.enabled
                              ? null
                              : () => setState(() => _obscure = !_obscure),
                          icon: _obscure
                              ? SvgPicture.asset(
                                  'assets/branding/auth_eye_closed.svg',
                                  width: 15,
                                  height: 15,
                                  excludeFromSemantics: true,
                                )
                              : const Icon(Icons.visibility_outlined, size: 20),
                        )
                      : widget.readOnly && widget.onTap != null
                      ? const Icon(Icons.calendar_month_outlined, size: 20)
                      : null),
            ),
          ),
        ),
        if (widget.helperText != null) ...[
          const SizedBox(height: 8),
          Text(
            tr(widget.helperText!),
            style: const TextStyle(
              fontSize: 11,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
