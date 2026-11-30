import 'dart:async';

import 'package:flutter/material.dart';

import 'guide_system.dart';

enum FeedbackKind { success, retry, info }

class GameFeedback {
  const GameFeedback({
    required this.message,
    required this.kind,
    this.duration,
  });

  final String message;
  final FeedbackKind kind;
  final Duration? duration;

  Duration get displayDuration =>
      duration ??
      switch (kind) {
        FeedbackKind.success => const Duration(milliseconds: 1300),
        FeedbackKind.retry => const Duration(milliseconds: 1700),
        FeedbackKind.info => const Duration(milliseconds: 2200),
      };
}

/// Shows one child-friendly feedback banner above the current route.
///
/// A new message replaces the previous one instead of building a queue. The
/// overlay is intentionally narrow, so only the banner itself receives taps.
class GameFeedbackOverlay {
  GameFeedbackOverlay._();

  static OverlayEntry? _entry;
  static Animation<double>? _routeAnimation;
  static AnimationStatusListener? _routeListener;

  static void show(BuildContext context, GameFeedback feedback) {
    dismiss();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AnimatedFeedbackBanner(
        feedback: feedback,
        onDismissed: () => _remove(entry),
      ),
    );
    _entry = entry;

    final routeAnimation = ModalRoute.of(context)?.animation;
    if (routeAnimation != null) {
      void listener(AnimationStatus status) {
        if (status == AnimationStatus.reverse ||
            status == AnimationStatus.dismissed) {
          _remove(entry);
        }
      }

      _routeAnimation = routeAnimation;
      _routeListener = listener;
      routeAnimation.addStatusListener(listener);
    }
    overlay.insert(entry);
  }

  static void dismiss() {
    final current = _entry;
    if (current != null) _remove(current);
  }

  static void _remove(OverlayEntry candidate) {
    if (!identical(_entry, candidate)) return;
    final animation = _routeAnimation;
    final listener = _routeListener;
    if (animation != null && listener != null) {
      animation.removeStatusListener(listener);
    }
    _routeAnimation = null;
    _routeListener = null;
    _entry = null;
    // An inserted entry can still report mounted=false before its first frame.
    // It must nevertheless be removed when rapid feedback replaces it.
    candidate.remove();
  }
}

class _AnimatedFeedbackBanner extends StatefulWidget {
  const _AnimatedFeedbackBanner({
    required this.feedback,
    required this.onDismissed,
  });

  final GameFeedback feedback;
  final VoidCallback onDismissed;

  @override
  State<_AnimatedFeedbackBanner> createState() =>
      _AnimatedFeedbackBannerState();
}

class _AnimatedFeedbackBannerState extends State<_AnimatedFeedbackBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 180),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.forward();
      _timer = Timer(widget.feedback.displayDuration, _hide);
    });
  }

  Future<void> _hide() async {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animationEnabled = (context
                .dependOnInheritedWidgetOfExactType<GuideAnimationScope>()
                ?.enabled ??
            true) &&
        !MediaQuery.disableAnimationsOf(context);
    final palette = switch (widget.feedback.kind) {
      FeedbackKind.success => (
          background: const Color(0xffe6fbdc),
          border: const Color(0xff49a934),
          foreground: const Color(0xff236b20),
          icon: Icons.star_rounded,
        ),
      FeedbackKind.retry => (
          background: const Color(0xfffff0c9),
          border: const Color(0xffff9f1c),
          foreground: const Color(0xff7a3b00),
          icon: Icons.refresh_rounded,
        ),
      FeedbackKind.info => (
          background: const Color(0xffe1f5ff),
          border: const Color(0xff159ad6),
          foreground: const Color(0xff07577d),
          icon: Icons.info_rounded,
        ),
    };

    final banner = Semantics(
      liveRegion: true,
      label: widget.feedback.message,
      child: GestureDetector(
        key: const ValueKey('game-feedback-banner'),
        behavior: HitTestBehavior.opaque,
        onTap: _hide,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width >= 600 ? 420 : 360,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.background,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.border, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(palette.icon, color: palette.foreground, size: 28),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      widget.feedback.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: palette.foreground,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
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

    final curved = CurvedAnimation(
      parent: _controller,
      curve: animationEnabled ? Curves.easeOutBack : Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    Widget animated = FadeTransition(opacity: curved, child: banner);
    if (animationEnabled) {
      animated = SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1.15),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: .92, end: 1).animate(curved),
          child: animated,
        ),
      );
    }

    return Positioned(
      top: MediaQuery.paddingOf(context).top + 74,
      left: 16,
      right: 16,
      child: Center(
          child: Material(type: MaterialType.transparency, child: animated)),
    );
  }
}
