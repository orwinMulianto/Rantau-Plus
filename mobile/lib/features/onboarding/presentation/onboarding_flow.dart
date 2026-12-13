import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:rantau_plus/features/onboarding/presentation/splash_page.dart';
import 'package:rantau_plus/features/onboarding/presentation/welcome_page.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.onGetStarted,
    required this.onSignIn,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow>
    with TickerProviderStateMixin {
  late final AnimationController _splashController;
  late final AnimationController _introController;
  late final Animation<Offset> _splashPosition;

  Timer? _timer;
  bool _showSplash = true;
  bool _introStarted = false;

  @override
  void initState() {
    super.initState();

    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _splashPosition = _splashController.drive(
      Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(0, -1),
      ).chain(CurveTween(curve: Curves.easeInOutCubic)),
    );

    _splashController.addListener(_revealWelcome);
    _splashController.addStatusListener(_onSplashStatus);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _timer = Timer(const Duration(milliseconds: 900), _startTransition);
    });
  }

  void _revealWelcome() {
    if (_splashController.value >= 0.45) {
      _startIntro();
    }
  }

  void _startIntro() {
    if (!mounted || _introStarted) return;
    _introStarted = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _introController.value = 1;
    } else {
      _introController.forward();
    }
  }

  void _onSplashStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;

    _startIntro();

    setState(() {
      _showSplash = false;
    });
  }

  void _startTransition() {
    if (!mounted) return;

    if (MediaQuery.disableAnimationsOf(context)) {
      _startIntro();

      setState(() {
        _showSplash = false;
      });
      return;
    }

    _splashController.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _splashController.removeListener(_revealWelcome);
    _splashController.removeStatusListener(_onSplashStatus);
    _splashController.dispose();
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: PopScope<Object?>(
        canPop: !_showSplash,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: _showSplash,
              child: ExcludeSemantics(
                excluding: _showSplash,
                child: RepaintBoundary(
                  child: WelcomePage(
                    introAnimation: _introController,
                    onGetStarted: widget.onGetStarted,
                    onSignIn: widget.onSignIn,
                  ),
                ),
              ),
            ),
            if (_showSplash)
              SlideTransition(
                position: _splashPosition,
                child: const RepaintBoundary(child: SplashPage()),
              ),
          ],
        ),
      ),
    );
  }
}
