import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Efek tekan tanpa splash persegi; area sentuh dan semantik tetap utuh.
class RantauPressSurface extends StatefulWidget {
  const RantauPressSurface({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
  });

  final VoidCallback onTap;
  final Widget child;
  final BorderRadius borderRadius;

  @override
  State<RantauPressSurface> createState() => _RantauPressSurfaceState();
}

class _RantauPressSurfaceState extends State<RantauPressSurface> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Semantics(
      button: true,
      child: AnimatedSlide(
        offset: _pressed && !reduceMotion ? const Offset(0, .015) : Offset.zero,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? .975 : 1,
          duration: duration,
          curve: Curves.easeOutCubic,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              border:
                  _focused &&
                      FocusManager.instance.highlightMode ==
                          FocusHighlightMode.traditional
                  ? Border.all(color: AppColors.primary, width: 2)
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                onHighlightChanged: (value) {
                  if (_pressed != value) setState(() => _pressed = value);
                },
                onFocusChange: (value) {
                  if (_focused != value) setState(() => _focused = value);
                },
                borderRadius: widget.borderRadius,
                splashFactory: NoSplash.splashFactory,
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bayangan dalam dilukis di tepi, tanpa saveLayer atau animasi blur.
class RantauInsetSurface extends StatelessWidget {
  const RantauInsetSurface({
    super.key,
    required this.color,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding = EdgeInsets.zero,
    this.shadowColor = const Color(0x29000000),
  });

  final Color color;
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Color shadowColor;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: borderRadius),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: CustomPaint(
          foregroundPainter: _InsetShadowPainter(borderRadius, shadowColor),
          child: Padding(padding: padding, child: child),
        ),
      ),
    ),
  );
}

class _InsetShadowPainter extends CustomPainter {
  const _InsetShadowPainter(this.radius, this.shadowColor);
  final BorderRadius radius;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final shape = radius.toRRect(rect);
    final outside = Path()..addRect(rect.inflate(32));
    void edge(Offset shift, Color color, double sigma) {
      final opening = Path()..addRRect(shape.shift(shift));
      canvas.drawPath(
        Path.combine(PathOperation.difference, outside, opening),
        Paint()
          ..color = color
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, sigma),
      );
    }

    canvas.save();
    canvas.clipRRect(shape);
    edge(const Offset(1.5, 3), shadowColor, 4);
    edge(const Offset(-1, -2), const Color(0x66FFFFFF), 2);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InsetShadowPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.shadowColor != shadowColor;
}
