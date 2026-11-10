import 'dart:math';

import 'package:flutter/material.dart';

enum GuideReaction { idle, point, speak, happy, retry, celebrate }

class GuideMessage {
  const GuideMessage({
    required this.bn,
    this.en,
    this.ar,
    this.reaction = GuideReaction.idle,
    this.audioCue,
  });

  final String bn;
  final String? en;
  final String? ar;
  final GuideReaction reaction;
  final String? audioCue;
}

class MascotGuideController extends ChangeNotifier {
  GuideMessage _message = const GuideMessage(
    bn: 'আজ কী শিখতে চাও?',
    reaction: GuideReaction.point,
  );

  GuideMessage get message => _message;

  void show(GuideMessage message) {
    _message = message;
    notifyListeners();
  }
}

class MascotGuide extends StatefulWidget {
  const MascotGuide({
    super.key,
    required this.message,
    this.compact = false,
    this.showBubble = true,
  });

  final GuideMessage message;
  final bool compact;
  final bool showBubble;

  @override
  State<MascotGuide> createState() => _MascotGuideState();
}

class _MascotGuideState extends State<MascotGuide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = context
            .dependOnInheritedWidgetOfExactType<GuideAnimationScope>()
            ?.enabled ??
        true;
    final imageHeight = widget.compact ? 84.0 : 180.0;
    final character = AnimatedBuilder(
      animation: _controller,
      child: Image.asset(
        'assets/images/guide/tiger_guide.png',
        key: const ValueKey('tiger-guide'),
        height: imageHeight,
        fit: BoxFit.contain,
      ),
      builder: (_, child) {
        if (!animate) return child!;
        final reaction = widget.message.reaction;
        final bounce = reaction == GuideReaction.celebrate ||
                reaction == GuideReaction.happy
            ? sin(_controller.value * pi) * 8
            : sin(_controller.value * pi) * 3;
        final turn = reaction == GuideReaction.retry
            ? sin(_controller.value * pi * 2) * .035
            : 0.0;
        return Transform.translate(
          offset: Offset(0, -bounce),
          child: Transform.rotate(angle: turn, child: child),
        );
      },
    );

    if (!widget.showBubble) return character;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: widget.compact ? 220 : 280),
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 10 : 14,
        vertical: widget.compact ? 8 : 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0xfffffff5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xffffb526), width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Text(
          widget.message.bn,
          key: ValueKey(widget.message.bn),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: widget.compact ? 13 : 16,
            fontWeight: FontWeight.w900,
            color: const Color(0xff5b2b14),
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [character, Flexible(child: bubble)],
    );
  }
}

class GuideAnimationScope extends InheritedWidget {
  const GuideAnimationScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  final bool enabled;

  @override
  bool updateShouldNotify(GuideAnimationScope oldWidget) =>
      oldWidget.enabled != enabled;
}

class GuideOverlay extends StatelessWidget {
  const GuideOverlay({super.key, required this.child, this.message});

  final Widget child;
  final String? message;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            right: 4,
            bottom: 5,
            child: SafeArea(
              child: IgnorePointer(
                child: Opacity(
                  opacity: .92,
                  child: MascotGuide(
                    compact: true,
                    showBubble: message != null,
                    message: GuideMessage(
                      bn: message ?? 'তুমি পারবে!',
                      reaction: GuideReaction.happy,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
}

class LetterStrokeLesson {
  const LetterStrokeLesson({
    required this.language,
    required this.letter,
    required this.strokes,
    this.tolerance = .13,
    this.completionThreshold = .68,
  });

  final String language;
  final String letter;
  final List<List<Offset>> strokes;
  final double tolerance;
  final double completionThreshold;
}

const letterStrokeLessons = <String, LetterStrokeLesson>{
  'bangla-অ': LetterStrokeLesson(language: 'bangla', letter: 'অ', strokes: [
    [Offset(.28, .18), Offset(.28, .82)],
    [Offset(.28, .26), Offset(.62, .24), Offset(.72, .44), Offset(.54, .58)],
    [Offset(.52, .58), Offset(.72, .72), Offset(.62, .84)],
  ]),
  'bangla-আ': LetterStrokeLesson(language: 'bangla', letter: 'আ', strokes: [
    [Offset(.24, .18), Offset(.24, .82)],
    [Offset(.24, .28), Offset(.58, .24), Offset(.68, .44), Offset(.48, .58)],
    [Offset(.60, .16), Offset(.60, .82)],
  ]),
  'bangla-ক': LetterStrokeLesson(language: 'bangla', letter: 'ক', strokes: [
    [Offset(.24, .20), Offset(.72, .20)],
    [Offset(.48, .20), Offset(.48, .80)],
    [Offset(.48, .48), Offset(.25, .68), Offset(.54, .82), Offset(.76, .60)],
  ]),
  'english-A': LetterStrokeLesson(language: 'english', letter: 'A', strokes: [
    [Offset(.20, .82), Offset(.50, .16), Offset(.80, .82)],
    [Offset(.34, .58), Offset(.66, .58)],
  ]),
  'english-B': LetterStrokeLesson(language: 'english', letter: 'B', strokes: [
    [Offset(.28, .16), Offset(.28, .84)],
    [Offset(.28, .16), Offset(.70, .18), Offset(.70, .48), Offset(.28, .49)],
    [Offset(.28, .49), Offset(.73, .50), Offset(.72, .82), Offset(.28, .84)],
  ]),
  'arabic-ا': LetterStrokeLesson(language: 'arabic', letter: 'ا', strokes: [
    [Offset(.54, .16), Offset(.50, .84)],
  ]),
  'arabic-ب': LetterStrokeLesson(language: 'arabic', letter: 'ب', strokes: [
    [Offset(.78, .38), Offset(.70, .70), Offset(.28, .70), Offset(.18, .48)],
    [Offset(.48, .82), Offset(.49, .84)],
  ]),
};
