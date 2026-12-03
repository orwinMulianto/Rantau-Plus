import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class RantauPressableButton extends StatefulWidget {
  const RantauPressableButton({
    super.key,
    required this.shadowColor,
    required this.builder,
  });

  final Color shadowColor;
  final Widget Function(WidgetStatesController states) builder;

  @override
  State<RantauPressableButton> createState() => _RantauPressableButtonState();
}

class _RantauPressableButtonState extends State<RantauPressableButton> {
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

