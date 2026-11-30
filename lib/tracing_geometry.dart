import 'dart:math';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';

const tracingViewBox = Rect.fromLTWH(0, 0, 1000, 1000);

class TraceAssistConfig {
  const TraceAssistConfig({
    this.startTolerance = 140,
    this.pathTolerance = 120,
    this.touchToleranceDp = 56,
    this.maxStartFraction = .25,
    this.requiredCoverage = .55,
    this.snapToPath = true,
    this.preserveProgress = true,
    this.autoFinish = true,
    this.allowStartAnywhere = true,
    this.bidirectional = true,
    this.coverageSegments = 48,
    this.idleHintDelay = const Duration(seconds: 3),
  });

  final double startTolerance;
  final double pathTolerance;
  final double touchToleranceDp;
  final double maxStartFraction;
  final double requiredCoverage;
  final bool snapToPath;
  final bool preserveProgress;
  final bool autoFinish;
  final bool allowStartAnywhere;
  final bool bidirectional;
  final int coverageSegments;
  final Duration idleHintDelay;
}

const guidedEasyTraceAssist = TraceAssistConfig();

class LetterStrokeLesson {
  const LetterStrokeLesson({
    required this.id,
    required this.language,
    required this.letter,
    this.assetPath,
    this.legacyStrokes = const [],
    this.assist = guidedEasyTraceAssist,
  });

  final String id;
  final String language;
  final String letter;
  final String? assetPath;
  final List<List<Offset>> legacyStrokes;
  final TraceAssistConfig assist;
}

class PathProjection {
  const PathProjection(this.fraction, this.distance, this.position);
  final double fraction;
  final double distance;
  final Offset position;
}

bool canStartGuidedTrace(
  PathProjection projection,
  TraceAssistConfig config,
) =>
    projection.distance <= config.startTolerance &&
    (config.allowStartAnywhere ||
        projection.fraction <= config.maxStartFraction);

bool isGuidedStrokeComplete({
  required bool validStart,
  required double progress,
  required double requiredCoverage,
}) =>
    validStart && progress >= requiredCoverage;

class VectorStroke {
  VectorStroke({
    required this.order,
    required this.path,
    required this.guideFractions,
    required this.requiredCoverage,
  }) : metrics = path.computeMetrics().toList(growable: false);

  final int order;
  final Path path;
  final List<double> guideFractions;
  final double requiredCoverage;
  final List<PathMetric> metrics;

  double get length => metrics.fold(0, (sum, metric) => sum + metric.length);

  Offset pointAt(double fraction) {
    var target = length * fraction.clamp(0, 1);
    for (final metric in metrics) {
      if (target <= metric.length) {
        return metric.getTangentForOffset(target)?.position ??
            path.getBounds().center;
      }
      target -= metric.length;
    }
    final last = metrics.last;
    return last.getTangentForOffset(last.length)?.position ??
        path.getBounds().center;
  }

  PathProjection project(Offset point) {
    var bestDistance = double.infinity;
    var bestOffset = 0.0;
    var bestPosition = path.getBounds().center;
    var traversed = 0.0;
    for (final metric in metrics) {
      final step = max(3.0, metric.length / 180);
      for (var offset = 0.0; offset <= metric.length; offset += step) {
        final sample = metric.getTangentForOffset(offset)?.position;
        if (sample == null) continue;
        final distance = (sample - point).distance;
        if (distance < bestDistance) {
          bestDistance = distance;
          bestOffset = traversed + offset;
          bestPosition = sample;
        }
      }
      final end = metric.getTangentForOffset(metric.length)?.position;
      if (end != null && (end - point).distance < bestDistance) {
        bestDistance = (end - point).distance;
        bestOffset = traversed + metric.length;
        bestPosition = end;
      }
      traversed += metric.length;
    }
    return PathProjection(
      length == 0 ? 0 : bestOffset / length,
      bestDistance,
      bestPosition,
    );
  }

  Path extractFractionRange(double startFraction, double endFraction) {
    final result = Path();
    var start = length * startFraction.clamp(0, 1);
    var end = length * endFraction.clamp(0, 1);
    if (end < start) {
      final swap = start;
      start = end;
      end = swap;
    }
    var traversed = 0.0;
    for (final metric in metrics) {
      final metricStart = max(0.0, start - traversed);
      final metricEnd = min(metric.length, end - traversed);
      if (metricEnd > metricStart) {
        result.addPath(metric.extractPath(metricStart, metricEnd), Offset.zero);
      }
      traversed += metric.length;
      if (traversed >= end) break;
    }
    return result;
  }
}

class TraceCoverageRange {
  const TraceCoverageRange(this.start, this.end);

  final double start;
  final double end;
}

/// Records which parts of a stroke a child has visited. Coverage survives
/// pointer lifts and can grow in either direction.
class StrokeCoverageTracker {
  StrokeCoverageTracker({int segmentCount = 48})
      : segmentCount = max(8, segmentCount),
        _covered = List<bool>.filled(max(8, segmentCount), false);

  final int segmentCount;
  final List<bool> _covered;
  double? _lastFraction;

  double get coverage =>
      _covered.where((segment) => segment).length / segmentCount;

  bool get isEmpty => !_covered.any((segment) => segment);

  double get nextIncompleteFraction {
    final index = _covered.indexWhere((segment) => !segment);
    return index < 0 ? 1 : (index + .5) / segmentCount;
  }

  List<TraceCoverageRange> get ranges {
    final result = <TraceCoverageRange>[];
    var start = -1;
    for (var index = 0; index <= segmentCount; index++) {
      final covered = index < segmentCount && _covered[index];
      if (covered && start < 0) start = index;
      if (!covered && start >= 0) {
        result.add(
            TraceCoverageRange(start / segmentCount, index / segmentCount));
        start = -1;
      }
    }
    return result;
  }

  void begin(double fraction) {
    _lastFraction = fraction.clamp(0.0, 1.0);
    _mark(_lastFraction!);
  }

  void update(double fraction) {
    final next = fraction.clamp(0.0, 1.0);
    final previous = _lastFraction;
    if (previous == null) {
      begin(next);
      return;
    }
    _markRange(previous, next);
    _lastFraction = next;
  }

  void endGesture() => _lastFraction = null;

  void complete() {
    for (var index = 0; index < segmentCount; index++) {
      _covered[index] = true;
    }
    _lastFraction = null;
  }

  void clear() {
    for (var index = 0; index < segmentCount; index++) {
      _covered[index] = false;
    }
    _lastFraction = null;
  }

  void _mark(double fraction) {
    final index = min(segmentCount - 1, (fraction * segmentCount).floor());
    _covered[index] = true;
  }

  void _markRange(double a, double b) {
    final low = min(a, b);
    final high = max(a, b);
    final first = (low * segmentCount).floor().clamp(0, segmentCount - 1);
    final last = (high * segmentCount).floor().clamp(0, segmentCount - 1);
    for (var index = first; index <= last; index++) {
      _covered[index] = true;
    }
  }
}

class VectorLessonGeometry {
  const VectorLessonGeometry({
    required this.lesson,
    required this.viewBox,
    required this.strokes,
    required this.guideWidth,
    required this.traceWidth,
  });

  final LetterStrokeLesson lesson;
  final Rect viewBox;
  final List<VectorStroke> strokes;
  final double guideWidth;
  final double traceWidth;

  bool get isValid => strokes.isNotEmpty && traceWidth < guideWidth;
  bool get fitsViewBox => strokes.every((stroke) {
        final bounds = stroke.path.getBounds().inflate(guideWidth / 2);
        return viewBox.contains(bounds.topLeft) &&
            viewBox.contains(bounds.bottomRight);
      });
}

class TraceViewport {
  const TraceViewport(this.scale, this.offset);
  final double scale;
  final Offset offset;

  factory TraceViewport.contain(Size size, Rect viewBox) {
    final scale = min(size.width / viewBox.width, size.height / viewBox.height);
    return TraceViewport(
      scale,
      Offset((size.width - viewBox.width * scale) / 2 - viewBox.left * scale,
          (size.height - viewBox.height * scale) / 2 - viewBox.top * scale),
    );
  }

  Offset toViewBox(Offset canvasPoint) => (canvasPoint - offset) / scale;
  Offset toCanvas(Offset viewBoxPoint) => viewBoxPoint * scale + offset;
}

class TracingGeometryRepository {
  TracingGeometryRepository._();
  static final instance = TracingGeometryRepository._();
  final Map<String, VectorLessonGeometry> _cache = {};

  Future<VectorLessonGeometry> load(LetterStrokeLesson lesson) async {
    final cached = _cache[lesson.id];
    if (cached != null) return cached;
    final geometry = lesson.assetPath == null
        ? _legacyGeometry(lesson)
        : _parseSvg(lesson, await rootBundle.loadString(lesson.assetPath!));
    if (!geometry.isValid || !geometry.fitsViewBox) {
      throw FormatException('Invalid tracing geometry for ${lesson.id}');
    }
    _cache[lesson.id] = geometry;
    return geometry;
  }

  VectorLessonGeometry _parseSvg(LetterStrokeLesson lesson, String source) {
    String attribute(String source, String name, [String fallback = '']) =>
        RegExp('(?:^|\\s)${RegExp.escape(name)}="([^"]+)"')
            .firstMatch(source)
            ?.group(1) ??
        fallback;
    final viewBoxValues = attribute(source, 'viewBox', '0 0 1000 1000')
        .split(RegExp(r'\s+'))
        .map(double.parse)
        .toList();
    final strokes = <VectorStroke>[];
    for (final match in RegExp(r'<path\s+([^>]+)/?>').allMatches(source)) {
      final element = match.group(1)!;
      final d = attribute(element, 'd');
      if (d.isEmpty) continue;
      strokes.add(VectorStroke(
        order: int.parse(
            attribute(element, 'data-order', '${strokes.length + 1}')),
        path: parseSvgPathData(d),
        guideFractions: attribute(element, 'data-guides', '0')
            .split(',')
            .where((value) => value.isNotEmpty)
            .map(double.parse)
            .toList(growable: false),
        requiredCoverage: min(
          double.parse(attribute(element, 'data-required', '.72')),
          lesson.assist.requiredCoverage,
        ),
      ));
    }
    strokes.sort((a, b) => a.order.compareTo(b.order));
    return VectorLessonGeometry(
      lesson: lesson,
      viewBox: Rect.fromLTWH(viewBoxValues[0], viewBoxValues[1],
          viewBoxValues[2], viewBoxValues[3]),
      strokes: strokes,
      guideWidth: double.parse(attribute(source, 'data-guide-width', '52')),
      traceWidth: double.parse(attribute(source, 'data-trace-width', '22')),
    );
  }

  VectorLessonGeometry _legacyGeometry(LetterStrokeLesson lesson) {
    final strokes = <VectorStroke>[];
    for (var index = 0; index < lesson.legacyStrokes.length; index++) {
      final points = lesson.legacyStrokes[index];
      final path = Path();
      if (points.isNotEmpty) {
        path.moveTo(points.first.dx * 1000, points.first.dy * 1000);
        for (final point in points.skip(1)) {
          path.lineTo(point.dx * 1000, point.dy * 1000);
        }
      }
      strokes.add(VectorStroke(
        order: index + 1,
        path: path,
        guideFractions: const [0],
        requiredCoverage: lesson.assist.requiredCoverage,
      ));
    }
    return VectorLessonGeometry(
      lesson: lesson,
      viewBox: tracingViewBox,
      strokes: strokes,
      guideWidth: 52,
      traceWidth: 22,
    );
  }
}

const bengaliTracingLetters = <String>[
  'অ',
  'আ',
  'ই',
  'ঈ',
  'উ',
  'ঊ',
  'ঋ',
  'এ',
  'ঐ',
  'ও',
  'ঔ',
  'ক',
  'খ',
  'গ',
  'ঘ',
  'ঙ',
  'চ',
  'ছ',
  'জ',
  'ঝ',
  'ঞ',
  'ট',
  'ঠ',
  'ড',
  'ঢ',
  'ণ',
  'ত',
  'থ',
  'দ',
  'ধ',
  'ন',
  'প',
  'ফ',
  'ব',
  'ভ',
  'ম',
  'য',
  'র',
  'ল',
  'শ',
  'ষ',
  'স',
  'হ',
  'ড়',
  'ঢ়',
  'য়',
  'ৎ',
  'ং',
  'ঃ',
  'ঁ',
];

const englishTracingLetters = <String>[
  'A',
  'B',
  'C',
  'D',
  'E',
  'F',
  'G',
  'H',
  'I',
  'J',
  'K',
  'L',
  'M',
  'N',
  'O',
  'P',
  'Q',
  'R',
  'S',
  'T',
  'U',
  'V',
  'W',
  'X',
  'Y',
  'Z',
];

const arabicTracingLetters = <String>[
  'ا',
  'ب',
  'ت',
  'ث',
  'ج',
  'ح',
  'خ',
  'د',
  'ذ',
  'ر',
  'ز',
  'س',
  'ش',
  'ص',
  'ض',
  'ط',
  'ظ',
  'ع',
  'غ',
  'ف',
  'ق',
  'ك',
  'ل',
  'م',
  'ن',
  'ه',
  'و',
  'ي',
];

final Map<String, LetterStrokeLesson> letterStrokeLessons = {
  for (var index = 0; index < bengaliTracingLetters.length; index++)
    'bangla-${bengaliTracingLetters[index]}': LetterStrokeLesson(
      id: 'bangla-${bengaliTracingLetters[index]}',
      language: 'bangla',
      letter: bengaliTracingLetters[index],
      assetPath:
          'assets/tracing/bangla/bn_${(index + 1).toString().padLeft(2, '0')}.svg',
    ),
  for (var index = 0; index < englishTracingLetters.length; index++)
    'english-${englishTracingLetters[index]}': LetterStrokeLesson(
      id: 'english-${englishTracingLetters[index]}',
      language: 'english',
      letter: englishTracingLetters[index],
      assetPath:
          'assets/tracing/english/en_${(index + 1).toString().padLeft(2, '0')}.svg',
    ),
  for (var index = 0; index < arabicTracingLetters.length; index++)
    'arabic-${arabicTracingLetters[index]}': LetterStrokeLesson(
      id: 'arabic-${arabicTracingLetters[index]}',
      language: 'arabic',
      letter: arabicTracingLetters[index],
      assetPath:
          'assets/tracing/arabic/ar_${(index + 1).toString().padLeft(2, '0')}.svg',
    ),
};
