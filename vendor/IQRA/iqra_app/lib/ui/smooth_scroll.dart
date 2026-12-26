import 'package:flutter/material.dart';

/// A mouse-wheel controller tuned for desktop reading: each wheel notch covers
/// a useful amount of content while rapid wheel input accumulates smoothly.
/// Touch dragging, trackpads and keyboard scrolling retain Flutter's behaviour.
class SmoothScrollController extends ScrollController {
  SmoothScrollController({super.initialScrollOffset, super.keepScrollOffset, super.debugLabel});

  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics, ScrollContext context, ScrollPosition? oldPosition) {
    return _SmoothPosition(physics: physics, context: context, initialPixels: initialScrollOffset, keepScrollOffset: keepScrollOffset, oldPosition: oldPosition, debugLabel: debugLabel);
  }
}

class _SmoothPosition extends ScrollPositionWithSingleContext {
  _SmoothPosition({required super.physics, required super.context, super.initialPixels, super.keepScrollOffset, super.oldPosition, super.debugLabel});

  double? _goal;

  @override
  void pointerScroll(double delta) {
    if (delta == 0) {
      goBallistic(0);
      return;
    }

    // Flutter's default mouse-wheel delta is deliberately small. On long
    // desktop pages that makes users spin the wheel repeatedly just to move
    // through a modest section. Increase the wheel step, but keep it bounded.
    const wheelMultiplier = 3.0;
    final scaledDelta = delta * wheelMultiplier;
    final goal = ((_goal ?? pixels) + scaledDelta).clamp(minScrollExtent, maxScrollExtent).toDouble();
    if (goal == pixels) {
      _goal = null;
      return;
    }

    _goal = goal;
    animateTo(
      goal,
      duration: const Duration(milliseconds: 190),
      curve: Curves.easeOutCubic,
    ).whenComplete(() {
      if (_goal == goal) _goal = null;
    });
  }

  @override
  void beginActivity(ScrollActivity? newActivity) {
    // A drag, fling or other user-driven activity takes over immediately.
    if (newActivity is! DrivenScrollActivity) _goal = null;
    super.beginActivity(newActivity);
  }
}
