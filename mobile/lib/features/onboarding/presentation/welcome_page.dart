import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:rantau_plus/core/theme/app_theme.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    super.key,
    required this.onGetStarted,
    required this.onSignIn,
    this.introAnimation = const AlwaysStoppedAnimation<double>(1.0),
  });

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;
  final Animation<double> introAnimation;

  static const _warmSurface = Color(0xFFFFF7EF);
  static const _dividerColor = Color(0xFFD2B6A1);

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    const buttonText = TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: 14,
      fontWeight: FontWeight.w800,
      height: 1.4,
    );

    final pagePosition = introAnimation.drive(
      Tween<Offset>(
        begin: const Offset(0, 0.035),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
    );

    final contentProgress = introAnimation.drive(
      CurveTween(curve: const Interval(0.16, 0.84, curve: Curves.easeOutCubic)),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SlideTransition(
        position: pagePosition,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 48,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(
                    child: _WelcomeArtwork(introAnimation: introAnimation),
                  ),
                  const SizedBox(height: 32),
                  FadeTransition(
                    opacity: contentProgress,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 318),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 292,
                                  ),
                                  child: Text(
                                    tr("Teman Perjalanan\nFinansialmu."),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge
                                        ?.copyWith(height: 38 / 32),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 292,
                                  ),
                                  child: Text(
                                    tr(
                                      "Rencanakan uang, ingat kewajiban, dan jalani hari dengan lebih tenang.",
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      height: 20 / 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 64),
                              _RaisedAction(
                                shadowColor: AppColors.accent,
                                builder: (states) => FilledButton(
                                  statesController: states,
                                  onPressed: onGetStarted,
                                  style: FilledButton.styleFrom(
                                    foregroundColor: _warmSurface,
                                    textStyle: buttonText,
                                  ),
                                  child: Text(tr("Mulai")),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 30),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: _dividerColor,
                                        thickness: 2,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        tr("Sudah punya akun?"),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          height: 1.4,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Divider(
                                        color: _dividerColor,
                                        thickness: 2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              _RaisedAction(
                                shadowColor: AppColors.primary,
                                builder: (states) => OutlinedButton(
                                  statesController: states,
                                  onPressed: onSignIn,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 14,
                                    ),
                                    backgroundColor: _warmSurface,
                                    foregroundColor: AppColors.textSecondary,
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                      width: 2,
                                    ),
                                    shape: const StadiumBorder(),
                                    textStyle: buttonText,
                                  ),
                                  child: Text(tr("Masuk")),
                                ),
                              ),
                            ],
                          ),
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
    );
  }
}

class _RaisedAction extends StatefulWidget {
  const _RaisedAction({required this.shadowColor, required this.builder});

  final Color shadowColor;
  final Widget Function(WidgetStatesController states) builder;

  @override
  State<_RaisedAction> createState() => _RaisedActionState();
}

class _RaisedActionState extends State<_RaisedAction> {
  final _states = WidgetStatesController();
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_handleStates);
  }

  void _handleStates() {
    // Native buttons may update their states while the tree is building.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncPressed();
      });
      return;
    }

    _syncPressed();
  }

  void _syncPressed() {
    if (!mounted) return;
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed == _pressed) return;

    setState(() {
      _pressed = pressed;
    });
  }

  @override
  void dispose() {
    _states.removeListener(_handleStates);
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedContainer(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(0, _pressed ? 4.0 : 0.0, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: widget.shadowColor,
            offset: _pressed ? Offset.zero : const Offset(0, 4),
          ),
        ],
      ),
      child: widget.builder(_states),
    );
  }
}

class _WelcomeArtwork extends StatelessWidget {
  const _WelcomeArtwork({required this.introAnimation});

  final Animation<double> introAnimation;

  static const _layers = [
    ('wave_back', Rect.fromLTWH(-55, 161, 485, 203)),
    ('bird', Rect.fromLTWH(131, 168, 144, 97)),
    ('wave_front', Rect.fromLTWH(-56, 178, 485, 187)),
    ('surface_curve', Rect.fromLTWH(-252, 287, 880, 821)),
    ('sun', Rect.fromLTWH(248, 98, 70, 70)),
    ('foot_left', Rect.fromLTWH(203.36, 252.27, 14, 12)),
    ('foot_right', Rect.fromLTWH(225, 252, 16, 13)),
  ];

  Animation<double> _progress(double begin, double end) {
    return introAnimation.drive(
      CurveTween(curve: Interval(begin, end, curve: Curves.easeOutCubic)),
    );
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final back = _progress(0, 0.52);
    final front = _progress(0.06, 0.60);
    final bird = _progress(0.14, 0.78);
    final sun = _progress(0.28, 1);

    return AspectRatio(
      aspectRatio: 402 / 340,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = constraints.maxWidth / 402;

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (final layer in _layers)
                Positioned(
                  left: layer.$2.left * scale,
                  top: layer.$2.top * scale,
                  width: layer.$2.width * scale,
                  height: layer.$2.height * scale,
                  child: _layer(
                    layer.$1,
                    scale: scale,
                    back: back,
                    front: front,
                    bird: bird,
                    sun: sun,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _layer(
    String name, {
    required double scale,
    required Animation<double> back,
    required Animation<double> front,
    required Animation<double> bird,
    required Animation<double> sun,
  }) {
    final picture = SvgPicture.asset('assets/branding/welcome_$name.svg');

    // The cream curve stays in place as the illustration's background.
    if (name == 'surface_curve') return picture;

    final progress = switch (name) {
      'wave_back' => back,
      'wave_front' => front,
      'sun' => sun,
      _ => bird,
    };

    // Bird and feet use the same absolute distance, keeping them attached.
    final rise = switch (name) {
      'wave_back' || 'wave_front' => 18.0,
      'sun' => 8.0,
      _ => 12.0,
    };

    return FadeTransition(
      opacity: progress,
      child: AnimatedBuilder(
        animation: progress,
        child: picture,
        builder: (context, child) {
          final moved = Transform.translate(
            offset: Offset(0, (1 - progress.value) * rise * scale),
            child: child,
          );

          if (name == 'sun') {
            return Transform.scale(
              scale: 0.88 + 0.12 * progress.value,
              child: moved,
            );
          }

          return moved;
        },
      ),
    );
  }
}
