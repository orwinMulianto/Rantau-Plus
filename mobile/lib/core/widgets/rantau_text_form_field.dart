import '../../l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:rantau_plus/core/theme/app_theme.dart';

/// Shared field surface: stronger shadow and an expanding error panel.
/// The caller owns and disposes the controller and focus node.
class RantauTextFormField extends FormField<String> {
  RantauTextFormField({
    super.key,
    required this.controller,
    required this.focusNode,
    super.validator,
    super.forceErrorText,
    super.enabled = true,
    Color? borderColor,
    double borderWidth = 1,
    TextStyle? style,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    Iterable<String>? autofillHints,
    bool obscureText = false,
    bool readOnly = false,
    VoidCallback? onTap,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool autocorrect = true,
    bool enableSuggestions = true,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
    InputDecoration decoration = const InputDecoration(),
  }) : super(
         initialValue: controller.text,
         builder: (field) => _InputSurface(
           focusNode: focusNode,
           error: field.errorText,
           normalBorderColor: borderColor,
           normalBorderWidth: borderWidth,
           child: TextField(
             controller: controller,
             focusNode: focusNode,
             enabled: enabled,
             style: style,
             keyboardType: keyboardType,
             textInputAction: textInputAction,
             autofillHints: autofillHints,
             obscureText: obscureText,
             readOnly: readOnly,
             onTap: onTap,
             inputFormatters: inputFormatters,
             textCapitalization: textCapitalization,
             scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 88),
             autocorrect: autocorrect,
             enableSuggestions: enableSuggestions,
             onChanged: (value) {
               if (field.value != value) field.didChange(value);
               onChanged?.call(value);
             },
             onSubmitted: onFieldSubmitted,
             decoration: decoration.copyWith(
               filled: true,
               fillColor: AppColors.surface,
               border: InputBorder.none,
               enabledBorder: InputBorder.none,
               disabledBorder: InputBorder.none,
               focusedBorder: InputBorder.none,
               errorBorder: InputBorder.none,
               focusedErrorBorder: InputBorder.none,
             ),
           ),
         ),
       );

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  FormFieldState<String> createState() => _RantauTextFormFieldState();
}

class _RantauTextFormFieldState extends FormFieldState<String> {
  RantauTextFormField get _field => widget as RantauTextFormField;

  @override
  void initState() {
    super.initState();
    _field.controller.addListener(_syncValue);
  }

  void _syncValue() {
    if (_field.controller.text != value) didChange(_field.controller.text);
  }

  @override
  void didUpdateWidget(covariant RantauTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != _field.controller) {
      oldWidget.controller.removeListener(_syncValue);
      _field.controller.addListener(_syncValue);
      setValue(_field.controller.text);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Localizations.maybeLocaleOf(context);
  }

  @override
  void reset() {
    _field.controller.text = widget.initialValue ?? '';
    super.reset();
  }

  @override
  void dispose() {
    _field.controller.removeListener(_syncValue);
    super.dispose();
  }
}

class _InputSurface extends StatelessWidget {
  const _InputSurface({
    required this.focusNode,
    required this.error,
    required this.child,
    this.normalBorderColor,
    this.normalBorderWidth = 1,
  });

  final FocusNode focusNode;
  final String? error;
  final Widget child;
  final Color? normalBorderColor;
  final double normalBorderWidth;

  // Shared error red matches the requested input state.
  static const errorColor = Color(0xFFFF4D5A);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: focusNode,
      child: child,
      builder: (context, input) {
        final invalid = error != null;
        final borderColor = invalid
            ? errorColor
            : focusNode.hasFocus
            ? AppColors.primary
            : normalBorderColor ?? AppColors.inputBorder;
        return AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: invalid ? errorColor : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color(0x30000000),
                blurRadius: 9,
                spreadRadius: 1,
                offset: Offset(0, 3),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: invalid
                  ? 2
                  : normalBorderWidth > 1
                  ? normalBorderWidth
                  : focusNode.hasFocus
                  ? 2
                  : 1,
            ),
          ),
          // Fixed inset prevents the text shifting as the border changes width.
          padding: const EdgeInsets.all(2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: input!,
                ),
                _InputErrorPanel(message: error),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InputErrorPanel extends StatefulWidget {
  const _InputErrorPanel({required this.message});

  final String? message;

  @override
  State<_InputErrorPanel> createState() => _InputErrorPanelState();
}

class _InputErrorPanelState extends State<_InputErrorPanel> {
  String _lastMessage = '';

  @override
  void initState() {
    super.initState();
    _lastMessage = widget.message ?? '';
  }

  @override
  void didUpdateWidget(covariant _InputErrorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the copy visible while the panel retracts.
    if (widget.message != null) _lastMessage = widget.message!;
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    final visible = widget.message?.isNotEmpty ?? false;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      excluding: !visible,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: visible ? 1 : 0),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: Semantics(
          liveRegion: visible,
          child: ColoredBox(
            color: _InputSurface.errorColor,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
              child: Text(
                localizeError(_lastMessage),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        builder: (context, progress, panel) => ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: progress,
            child: Opacity(
              opacity: progress,
              child: Transform.translate(
                offset: Offset(0, -6 * (1 - progress)),
                child: panel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
