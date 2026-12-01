import 'package:akkhor_bondhu/main.dart';
import 'package:akkhor_bondhu/privacy_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Bangla word parts preserve grapheme units', () {
    expect(bangla.firstWhere((item) => item.word == 'কলা').parts, ['ক', 'লা']);
    expect(bangla.firstWhere((item) => item.word == 'মাছ').parts, ['মা', 'ছ']);
  });

  test('catalog IDs and paths are unique and every bundled image exists', () {
    expect(objectCatalog.keys.toSet().length, objectCatalog.length);
    final paths = objectCatalog.values.map((item) => item.asset).toList();
    expect(paths.toSet().length, paths.length);
    for (final item in objectCatalog.values) {
      expect(File(item.asset).existsSync(), isTrue,
          reason: 'Missing ${item.id}: ${item.asset}');
    }
  });

  test('lesson cutouts are RGBA with transparent corners and safe margins',
      () async {
    expect(lessonTransparentImageIds.length, greaterThanOrEqualTo(59));
    for (final id in lessonTransparentImageIds) {
      final path = 'assets/images/transparent/$id.png';
      final bytes = File(path).readAsBytesSync();
      expect(bytes[25], 6, reason: '$id must use PNG RGBA color type');
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final data = rgba!.buffer.asUint8List();
      int alphaAt(int x, int y) => data[(y * image.width + x) * 4 + 3];
      expect(alphaAt(0, 0), 0, reason: '$id top-left corner');
      expect(alphaAt(image.width - 1, 0), 0, reason: '$id top-right corner');
      expect(alphaAt(0, image.height - 1), 0, reason: '$id bottom-left');
      expect(alphaAt(image.width - 1, image.height - 1), 0,
          reason: '$id bottom-right');
      var minX = image.width, minY = image.height, maxX = 0, maxY = 0;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          if (alphaAt(x, y) > 8) {
            minX = min(minX, x);
            minY = min(minY, y);
            maxX = max(maxX, x);
            maxY = max(maxY, y);
          }
        }
      }
      expect(minX, greaterThanOrEqualTo((image.width * .11).floor()),
          reason: '$id left margin');
      expect(minY, greaterThanOrEqualTo((image.height * .11).floor()),
          reason: '$id top margin');
      expect(maxX, lessThanOrEqualTo((image.width * .89).ceil()),
          reason: '$id right margin');
      expect(maxY, lessThanOrEqualTo((image.height * .89).ceil()),
          reason: '$id bottom margin');
      image.dispose();
      codec.dispose();
    }
  });

  test('audio manifest resolves every bundled offline clip', () {
    final json =
        jsonDecode(File('assets/data/audio_manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final manifest = AudioManifest.fromJson(json);
    expect(manifest.version, 2);
    expect(manifest.pronunciation['bangla']?.length, bangla.length);
    expect(manifest.pronunciation['english']?.length, english.length);
    expect(manifest.pronunciation['arabic']?.length, arabic.length);
    expect(
        manifest.lessonPath('bangla', 0), 'assets/audio/voice/bangla/00.mp3');
    expect(manifest.lessonPath('english', 25),
        'assets/audio/voice/english/25.mp3');
    expect(
        manifest.lessonPath('arabic', 27), 'assets/audio/voice/arabic/27.mp3');
    expect(manifest.lessonPath('bangla', 999), isNull);
    expect(
        manifest.vocabulary['bangla'],
        containsAll(<String>{
          ...wordGameBangla.map((item) => item.imageId),
        }));
    expect(
        manifest.vocabulary['english'],
        containsAll(<String>{
          ...wordGameEnglish.map((item) => item.imageId),
        }));
    expect(
      manifest.allPaths,
      contains('assets/audio/vocabulary/english/fish.mp3'),
    );
    expect(manifest.allPaths.toSet().length, manifest.allPaths.length);
    for (final path in manifest.allPaths) {
      expect(File(path).existsSync(), isTrue, reason: 'Missing audio: $path');
      expect(File(path).lengthSync(), greaterThan(500),
          reason: 'Empty audio: $path');
    }
  });

  test('sound preference prevents voice and effect playback', () async {
    await AudioService.instance
        .initialize(soundEnabled: true, musicEnabled: false);
    await AudioService.instance.setPreferences(sound: false);
    expect(await AudioService.instance.playGuide('great'), isFalse);
    expect(await AudioService.instance.playEffect('correct'), isFalse);
    await AudioService.instance.setPreferences(sound: true);
  });

  test('audio manifest remains compatible with legacy Bangla vocabulary', () {
    final manifest = AudioManifest.fromJson({
      'version': 1,
      'pronunciation': <String, dynamic>{
        'bangla': <String>[],
        'english': <String>[],
        'arabic': <String>[],
      },
      'vocabulary': <String>['fish'],
      'guide': <String, String>{},
      'effects': <String, String>{},
      'music': <String, String>{},
    });
    expect(manifest.vocabulary['bangla'], contains('fish'));
    expect(manifest.vocabulary['english'], isNull);
  });

  test('all game and discovery references resolve to catalog entries', () {
    final references = <String>{
      ...quizIds,
      ...countableIds,
      ...discoveryWorlds.values.expand((ids) => ids)
    };
    expect(references.every(objectCatalog.containsKey), isTrue);
    expect(
        discoveryWorlds['market']!
            .every((id) => objectCatalog[id]!.category == 'fruits'),
        isTrue);
    expect(
        discoveryWorlds['toys']!
            .every((id) => objectCatalog[id]!.category == 'toys'),
        isTrue);
    final lessons = [...bangla, ...english, ...arabic];
    expect(lessons.every((item) => objectCatalog.containsKey(item.imageId)),
        isTrue);
  });

  test('representative language lessons map to their exact subjects', () {
    String id(List<Item> items, String letter) =>
        items.firstWhere((item) => item.letter == letter).imageId;

    expect(id(bangla, 'আ'), 'mango');
    expect(id(bangla, 'ক'), 'banana');
    expect(id(bangla, 'ম'), 'fish');
    expect(id(bangla, 'ব'), 'book');
    expect(id(bangla, 'প'), 'parrot');
    expect(id(english, 'A a'), 'apple');
    expect(id(english, 'B b'), 'ball');
    expect(id(english, 'C c'), 'cat');
    expect(id(english, 'D d'), 'dog');
    expect(id(english, 'E e'), 'elephant');
    expect(id(english, 'F f'), 'fish');
    expect(id(arabic, 'ا'), 'lion');
    expect(id(arabic, 'ب'), 'door');
    expect(EducationalContentRepository.unresolvedLessonImageIds, isEmpty);
  });

  test('cat and dog lessons use their own exact image IDs', () {
    expect(english.firstWhere((item) => item.word == 'Cat').imageId, 'cat');
    expect(english.firstWhere((item) => item.word == 'Dog').imageId, 'dog');
    expect(
        english
            .where((item) => !['Cat', 'Dog'].contains(item.word))
            .any((item) => item.imageId == 'cat' || item.imageId == 'dog'),
        isFalse);
  });

  test('expanded game pool contains more than fifty valid images', () {
    expect(quizIds.length, greaterThanOrEqualTo(50));
    expect(quizIds.toSet().length, quizIds.length);
    expect(quizIds.every(objectCatalog.containsKey), isTrue);
  });

  test('quiz sessions use expanded difficulty-specific round counts', () {
    expect(quizRoundCount(Difficulty.easy), 10);
    expect(quizRoundCount(Difficulty.medium), 15);
    expect(quizRoundCount(Difficulty.challenge), 20);
  });

  test('a twenty-question quiz session has no repeated subject', () {
    final deck = QuestionDeck<String>(quizIds, random: Random(23));
    final session = List.generate(20, (_) => deck.next());
    expect(session.toSet().length, 20);
  });

  test('question deck consumes unique items and avoids rollover repeat', () {
    final deck = QuestionDeck<int>([1, 2, 3], random: Random(7));
    final firstCycle = [deck.next(), deck.next(), deck.next()];
    expect(firstCycle.toSet().length, 3);
    final previous = firstCycle.last;
    expect(deck.next(), isNot(previous));
  });

  test('Bangla number formatting supports zero through one hundred', () {
    expect(banglaNumber(0), '০');
    expect(banglaNumber(57), '৫৭');
    expect(banglaNumber(100), '১০০');
  });

  test('number UI metrics keep child-friendly minimum sizes', () {
    final phone = NumberUiMetrics.fromWidth(360);
    expect(phone.menuHeight, 144);
    expect(phone.countObjectSize, 96);
    expect(phone.answerWidth, 104);
    expect(phone.answerHeight, 72);
    expect(phone.numberSize, 132);
    expect(phone.mascotStripHeight, 74);
    final tablet = NumberUiMetrics.fromWidth(800);
    expect(tablet.menuHeight, 154);
    expect(tablet.countObjectSize, 120);
    expect(tablet.answerWidth, 132);
    expect(tablet.answerHeight, 84);
    expect(tablet.numberSize, 176);
    expect(tablet.mascotStripHeight, 96);
  });

  testWidgets('number menu uses large cards on phone and tablet',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: Numbers(key: ValueKey(size))),
      ));
      await tester.pump();
      expect(
          find.byKey(const ValueKey('number-menu-recognize')), findsOneWidget);
      final cardSize =
          tester.getSize(find.byKey(const ValueKey('number-menu-recognize')));
      expect(
          cardSize.height, greaterThanOrEqualTo(size.width >= 600 ? 150 : 140));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('number activities use large displays and answer buttons',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Numbers()),
    ));
    await tester.tap(find.byKey(const ValueKey('number-menu-recognize')));
    await tester.pump();
    final display =
        tester.widget<Text>(find.byKey(const ValueKey('number-main-display')));
    expect(display.style!.fontSize, 132);
    final answerFinder = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('number-answer-');
    });
    expect(answerFinder, findsWidgets);
    for (final element in answerFinder.evaluate()) {
      final answerSize = tester.getSize(
          find.byElementPredicate((candidate) => candidate == element));
      expect(answerSize.width, greaterThanOrEqualTo(104));
      expect(answerSize.height, greaterThanOrEqualTo(72));
    }
  });

  testWidgets('number mascot never covers answer buttons', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: Numbers(key: ValueKey('overlap-$size'))),
      ));
      await tester
          .tap(find.byKey(const ValueKey('number-difficulty-challenge')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('number-menu-recognize')));
      await tester.pump();

      final mascot = find.byKey(const ValueKey('number-mascot'));
      expect(mascot, findsOneWidget);
      final mascotRect = tester.getRect(mascot);
      final answers = find.byWidgetPredicate((widget) {
        final key = widget.key;
        return key is ValueKey<String> &&
            key.value.startsWith('number-answer-');
      });
      expect(answers, findsNWidgets(6));
      for (final element in answers.evaluate()) {
        final answerFinder =
            find.byElementPredicate((candidate) => candidate == element);
        expect(mascotRect.overlaps(tester.getRect(answerFinder)), isFalse);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('counting and comparison visuals remain large', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Numbers()),
    ));
    await tester.tap(find.text('চ্যালেঞ্জ • ৭–৮ বছর'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('number-menu-count')));
    await tester.pump();
    final objects = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> &&
          key.value.startsWith('number-count-object-');
    });
    expect(objects, findsWidgets);
    for (final element in objects.evaluate()) {
      final objectSize = tester.getSize(
          find.byElementPredicate((candidate) => candidate == element));
      expect(objectSize.width, greaterThanOrEqualTo(96));
      expect(objectSize.height, greaterThanOrEqualTo(96));
    }

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    final compareMenu = find.byKey(const ValueKey('number-menu-compare'));
    await tester.ensureVisible(compareMenu);
    await tester.pump();
    await tester.tap(compareMenu);
    await tester.pump();
    final comparisonCards = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('number-compare-');
    });
    expect(comparisonCards, findsNWidgets(2));
    for (final element in comparisonCards.evaluate()) {
      final cardSize = tester.getSize(
          find.byElementPredicate((candidate) => candidate == element));
      expect(cardSize.width, greaterThanOrEqualTo(140));
      expect(cardSize.height, greaterThanOrEqualTo(160));
    }
  });

  test('word games use explicit grapheme arrays', () {
    expect(wordGameBangla.length, greaterThanOrEqualTo(10));
    expect(wordGameEnglish.length, greaterThanOrEqualTo(10));
    expect(wordGameBangla.every((item) => item.parts.isNotEmpty), isTrue);
  });

  testWidgets('word game exposes replay audio in both language modes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AudioService.instance
        .initialize(soundEnabled: true, musicEnabled: false);
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Word()),
    ));
    await tester.pump();
    expect(find.byKey(const ValueKey('word-audio-replay')), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.byKey(const ValueKey('word-audio-replay')), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
  });

  test('rewards and progress update without penalties', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    state.complete(3);
    expect(state.stars, 131);
    expect(state.games, 1);
    expect(state.xp, 55);
  });

  test('child name is optional and legacy default Rafi migrates away',
      () async {
    SharedPreferences.setMockInitialValues({'name': 'রাফি'});
    final state = AppState();
    await state.load();
    expect(state.name, isEmpty);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('name'), isFalse);
    expect(preferences.getBool('profileNameOptionalV1'), isTrue);
  });

  test('a user-provided name persists and can be removed', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    expect(state.name, isEmpty);

    await state.updateName('  সারা  ');
    expect(state.name, 'সারা');
    var preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('name'), 'সারা');

    final restored = AppState();
    await restored.load();
    expect(restored.name, 'সারা');
    await restored.updateName('   ');
    expect(restored.name, isEmpty);
    preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('name'), isFalse);
  });

  test('progress reset also clears the optional child name', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await state.updateName('আরিফ');
    await state.reset();
    expect(state.name, isEmpty);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('name'), isFalse);
  });

  testWidgets('profile adds edits and clears an optional name', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Profile()),
    ));

    expect(find.text('রাফি'), findsNothing);
    expect(find.text('নাম যোগ করুন'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-name-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('profile-name-field')), 'সারা');
    await tester.tap(find.byKey(const ValueKey('profile-name-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-name')), findsOneWidget);
    expect(find.text('সারা'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('profile-name-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-name-clear')));
    await tester.pumpAndSettle();
    expect(find.text('সারা'), findsNothing);
    expect(find.text('নাম যোগ করুন'), findsOneWidget);
  });

  testWidgets('home greeting has no invented name or blank second line',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Scaffold(body: Home())),
    ));
    expect(find.text('আসসালামু আলাইকুম!'), findsOneWidget);
    expect(find.textContaining('রাফি'), findsNothing);
  });

  testWidgets('splash initializes automatically and opens home once',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    final testRouter = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const Welcome()),
      GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: Text('TEST HOME'))),
    ]);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp.router(routerConfig: testRouter),
      ),
    );
    expect(find.text('অক্ষর'), findsOneWidget);
    expect(find.text('বন্ধু'), findsOneWidget);
    expect(find.text('শুরু করুন'), findsNothing);
    expect(find.byKey(const ValueKey('splash-progress')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('TEST HOME'), findsOneWidget);
  });

  test('all 104 tracing lessons share valid Guided Easy SVG geometry',
      () async {
    expect(letterStrokeLessons.length, 104);
    expect(
        letterStrokeLessons.values
            .where((lesson) => lesson.language == 'bangla')
            .length,
        50);
    expect(
        letterStrokeLessons.values
            .where((lesson) => lesson.language == 'english')
            .length,
        26);
    expect(
        letterStrokeLessons.values
            .where((lesson) => lesson.language == 'arabic')
            .length,
        28);
    expect(letterStrokeLessons.values.map((lesson) => lesson.id).toSet().length,
        104);
    for (final lesson in letterStrokeLessons.values) {
      expect(File(lesson.assetPath!).existsSync(), isTrue,
          reason: 'Missing ${lesson.assetPath}');
      final geometry = await TracingGeometryRepository.instance.load(lesson);
      expect(geometry.isValid, isTrue, reason: lesson.id);
      expect(geometry.fitsViewBox, isTrue, reason: lesson.id);
      expect(geometry.viewBox, tracingViewBox);
      expect(geometry.traceWidth, lessThan(geometry.guideWidth));
      expect(
          geometry.strokes.map((stroke) => stroke.order),
          orderedEquals(
              List.generate(geometry.strokes.length, (index) => index + 1)));
      for (final stroke in geometry.strokes) {
        expect(stroke.length, greaterThan(0));
        expect(stroke.requiredCoverage, lessThanOrEqualTo(.55));
        for (final fraction in stroke.guideFractions) {
          final point = stroke.pointAt(fraction);
          final projection = stroke.project(point);
          expect(projection.distance, lessThan(geometry.traceWidth));
          expect((projection.position - point).distance,
              lessThan(geometry.traceWidth));
        }
      }
    }
  });

  test('representative Bengali, English and Arabic letters resolve', () async {
    for (final key in [
      'bangla-অ',
      'bangla-আ',
      'bangla-ক',
      'bangla-খ',
      'bangla-গ',
      'english-A',
      'english-B',
      'english-C',
      'english-D',
      'english-Z',
      'arabic-ا',
      'arabic-ب',
      'arabic-ج',
      'arabic-ي',
    ]) {
      final geometry = await TracingGeometryRepository.instance
          .load(letterStrokeLessons[key]!);
      expect(geometry.strokes, isNotEmpty, reason: key);
    }
  });

  test('Guided Easy accepts near starts and completes at 55 percent', () {
    expect(guidedEasyTraceAssist.startTolerance, 140);
    expect(guidedEasyTraceAssist.pathTolerance, 120);
    expect(guidedEasyTraceAssist.maxStartFraction, .25);
    expect(guidedEasyTraceAssist.requiredCoverage, .55);
    expect(guidedEasyTraceAssist.snapToPath, isTrue);
    expect(guidedEasyTraceAssist.preserveProgress, isTrue);
    expect(guidedEasyTraceAssist.autoFinish, isTrue);
    expect(guidedEasyTraceAssist.allowStartAnywhere, isTrue);
    expect(guidedEasyTraceAssist.bidirectional, isTrue);
    expect(guidedEasyTraceAssist.touchToleranceDp, 56);
    expect(
        canStartGuidedTrace(
          const PathProjection(.10, 100, Offset(10, 10)),
          guidedEasyTraceAssist,
        ),
        isTrue);
    expect(
        canStartGuidedTrace(
          const PathProjection(.30, 20, Offset(10, 10)),
          guidedEasyTraceAssist,
        ),
        isTrue);
    expect(
        isGuidedStrokeComplete(
          validStart: true,
          progress: .55,
          requiredCoverage: .55,
        ),
        isTrue);
    expect(
        isGuidedStrokeComplete(
          validStart: true,
          progress: .54,
          requiredCoverage: .55,
        ),
        isFalse);
  });

  test('magnetic coverage persists and grows in both directions', () {
    final coverage = StrokeCoverageTracker(segmentCount: 40);
    coverage.begin(.7);
    coverage.update(.4);
    coverage.endGesture();
    final firstPass = coverage.coverage;
    expect(firstPass, greaterThanOrEqualTo(.3));

    coverage.begin(.4);
    coverage.update(.1);
    coverage.endGesture();
    expect(coverage.coverage, greaterThan(firstPass));
    expect(coverage.coverage, greaterThanOrEqualTo(.55));
    expect(coverage.ranges, isNotEmpty);

    coverage.complete();
    expect(coverage.coverage, 1);
    coverage.clear();
    expect(coverage.isEmpty, isTrue);
  });

  test('trace progress uses a thick stroked path instead of filling shapes',
      () async {
    final geometry = await TracingGeometryRepository.instance
        .load(letterStrokeLessons['bangla-আ']!);
    final paint = TracePaint.progressPaint(geometry);
    expect(paint.style, PaintingStyle.stroke);
    expect(paint.strokeCap, StrokeCap.round);
    expect(paint.strokeJoin, StrokeJoin.round);
    expect(paint.strokeWidth, closeTo(geometry.guideWidth * 1.12, .001));
    expect(paint.strokeWidth, lessThan(geometry.guideWidth * 1.45));
  });

  test('tracing viewBox scales proportionally on Android sizes', () {
    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280)
    ]) {
      final viewport = TraceViewport.contain(size, tracingViewBox);
      final center = viewport.toCanvas(tracingViewBox.center);
      expect(viewport.toViewBox(center).dx, closeTo(500, .001));
      expect(viewport.toViewBox(center).dy, closeTo(500, .001));
      expect(viewport.scale, greaterThan(0));
    }
  });

  testWidgets('trace language tabs expose separate letter selectors',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Trace()),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('trace-letter-bangla-অ')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('trace-language-english')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
        find.byKey(const ValueKey('trace-letter-english-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('trace-letter-bangla-অ')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('trace-language-arabic')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('trace-letter-arabic-ا')), findsOneWidget);
    expect(find.byKey(const ValueKey('trace-letter-english-A')), findsNothing);
  });

  testWidgets('picture quiz locks rapid taps and advances automatically',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Quiz()),
    ));

    String visibleQuestion() => quizIds.firstWhere((id) =>
        find.text('${objectCatalog[id]!.bn} কোনটি?').evaluate().isNotEmpty);

    final first = visibleQuestion();
    expect(find.text('রাউন্ড 1/10 • ⭐ 0'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('quiz-answer-$first')));
    await tester.tap(find.byKey(ValueKey('quiz-answer-$first')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('রাউন্ড 1/10 • ⭐ 1'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('রাউন্ড 2/10 • ⭐ 1'), findsOneWidget);
    expect(visibleQuestion(), isNot(first));
    await tester.pump(const Duration(milliseconds: 700));
  });

  testWidgets('wrong picture keeps the current question without penalty',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Quiz()),
    ));
    final correct = quizIds.firstWhere((id) =>
        find.text('${objectCatalog[id]!.bn} কোনটি?').evaluate().isNotEmpty);
    final wrong = quizIds.firstWhere(
      (id) =>
          id != correct &&
          find.byKey(ValueKey('quiz-option-$id')).evaluate().isNotEmpty,
    );
    await tester.tap(find.byKey(ValueKey('quiz-answer-$wrong')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('রাউন্ড 1/10 • ⭐ 0'), findsOneWidget);
    expect(find.text('${objectCatalog[correct]!.bn} কোনটি?'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1800));
  });

  testWidgets('quiz images fill large responsive cards on phones and tablets',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Quiz(listen: true)),
      ));
      await tester.pump();
      expect(find.byKey(const ValueKey('quiz-answer-grid')), findsOneWidget);
      expect(tester.takeException(), isNull);
      final photoSize = tester.getSize(find.byType(Photo).first);
      expect(photoSize.width, greaterThan(150), reason: '$size');
      expect(photoSize.height, greaterThan(150), reason: '$size');
    }
  });

  testWidgets('unified home shows guide and all primary destinations',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Scaffold(body: Home())),
    ));
    expect(find.byKey(const ValueKey('tiger-guide')), findsOneWidget);
    expect(find.text('বাংলা শেখা'), findsOneWidget);
    expect(find.text('English ABC'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('সংখ্যার জগৎ'), findsOneWidget);
  });

  testWidgets('home provides Material and fits a small Android viewport',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();

    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Home()),
    ));
    await tester.pump();

    expect(find.byType(Chip), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('trace demonstrates once then enters a clean practice phase',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Trace()),
    ));
    expect(find.byKey(const ValueKey('trace-canvas')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('trace-letter-bangla-অ')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('trace-canvas')), findsOneWidget);
    expect(find.text('আগে ভালো করে দেখো'), findsOneWidget);
    Listener canvasListener() => tester.widget<Listener>(
          find.byKey(const ValueKey('trace-canvas')),
        );
    TracePaint painter() => tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byKey(const ValueKey('trace-canvas')),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter! as TracePaint;
    expect(canvasListener().onPointerDown, isNull);
    expect(painter().phase, TracePhase.demonstrating);
    for (var tick = 0;
        tick < 40 && painter().phase != TracePhase.practicing;
        tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('trace-replay')), findsOneWidget);
    expect(find.text('শেষ করেছি'), findsNothing);
    expect(canvasListener().onPointerDown, isNotNull);
    expect(painter().phase, TracePhase.practicing);
    expect(painter().demonstrationOpacity, 0);
  });

  testWidgets('trace replay preserves user strokes and clear does not replay',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Trace()),
    ));
    await tester.tap(find.byKey(const ValueKey('trace-letter-bangla-অ')));
    await tester.pump(const Duration(milliseconds: 350));
    TracePaint painter() => tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byKey(const ValueKey('trace-canvas')),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter! as TracePaint;
    for (var tick = 0;
        tick < 40 && painter().phase != TracePhase.practicing;
        tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final canvasFinder = find.byKey(const ValueKey('trace-canvas'));
    final geometry = painter().geometry!;
    final stroke = geometry.strokes.first;
    final canvasSize = tester.getSize(canvasFinder);
    final canvasTopLeft = tester.getTopLeft(canvasFinder);
    final viewport = TraceViewport.contain(canvasSize, geometry.viewBox);
    final gesture = await tester.startGesture(
      canvasTopLeft + viewport.toCanvas(stroke.pointAt(0)),
    );
    for (final fraction in const [.15, .3, .45, .6]) {
      await gesture.moveTo(
        canvasTopLeft + viewport.toCanvas(stroke.pointAt(fraction)),
      );
    }
    await gesture.up();
    await tester.pump();
    expect(painter().strokeCoverage.first.coverage, 1);

    await tester.tap(find.byKey(const ValueKey('trace-replay')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter().phase, TracePhase.demonstrating);
    expect(painter().strokeCoverage.first.coverage, 1);
    for (var tick = 0;
        tick < 35 && painter().phase == TracePhase.demonstrating;
        tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(painter().phase, TracePhase.practicing);
    expect(painter().strokeCoverage.first.coverage, 1);

    await tester.tap(find.byKey(const ValueKey('trace-clear')));
    await tester.pump();
    expect(painter().phase, TracePhase.practicing);
    expect(painter().strokeCoverage.every((item) => item.isEmpty), isTrue);
  });

  testWidgets('reduced animation shows briefly then starts practice',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    state.animations = false;
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Trace()),
    ));
    await tester.tap(find.byKey(const ValueKey('trace-letter-bangla-অ')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('trace-canvas')), findsOneWidget);
    for (var tick = 0;
        tick < 15 && find.text('এবার তুমি নিজে লেখো').evaluate().isEmpty;
        tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('এবার তুমি নিজে লেখো'), findsOneWidget);
    expect(find.byKey(const ValueKey('trace-replay')), findsOneWidget);
  });

  testWidgets('immersive trace completes once and waits for the next button',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    final initialStars = state.stars;
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Trace()),
    ));

    await tester.tap(find.byKey(const ValueKey('trace-language-english')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('trace-letter-english-C')));
    await tester.pump(const Duration(milliseconds: 350));

    final canvasFinder = find.byKey(const ValueKey('trace-canvas'));
    TracePaint painter() => tester
        .widget<CustomPaint>(
          find.descendant(
            of: canvasFinder,
            matching: find.byType(CustomPaint),
          ),
        )
        .painter! as TracePaint;
    for (var tick = 0;
        tick < 40 && painter().phase != TracePhase.practicing;
        tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final geometry = painter().geometry!;
    final canvasSize = tester.getSize(canvasFinder);
    final canvasTopLeft = tester.getTopLeft(canvasFinder);
    final viewport = TraceViewport.contain(canvasSize, geometry.viewBox);
    for (final stroke in geometry.strokes) {
      final gesture = await tester.startGesture(
        canvasTopLeft + viewport.toCanvas(stroke.pointAt(0)),
      );
      for (final fraction in const [.15, .3, .45, .6]) {
        await gesture.moveTo(
          canvasTopLeft + viewport.toCanvas(stroke.pointAt(fraction)),
        );
      }
      await gesture.up();
      await tester.pump();
    }
    await tester.pump();

    expect(painter().phase, TracePhase.completed);
    expect(find.byKey(const ValueKey('trace-next')), findsOneWidget);
    expect(state.tracedLetters, contains('english-C'));
    expect(state.stars, initialStars + 2);

    await tester.tap(find.byKey(const ValueKey('trace-next')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(painter().geometry!.lesson.id, 'english-D');
    expect(state.stars, initialStars + 2,
        reason: 'Opening the next lesson must not award another star');
  });

  testWidgets('learning card is above the bottom alphabet book',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Learn(lang: 'bangla')),
      ),
    );

    final cardTop =
        tester.getTopLeft(find.byKey(const ValueKey('learning-card'))).dy;
    final bookTop =
        tester.getTopLeft(find.byKey(const ValueKey('alphabet-book'))).dy;
    expect(cardTop, lessThan(bookTop));
    expect(find.text('স্বরবর্ণ'), findsOneWidget);
    expect(find.text('ব্যঞ্জনবর্ণ'), findsOneWidget);
    expect(find.text('বাংলা শেখা'), findsNothing);
    expect(find.byType(MascotGuide), findsNothing);
    expect(find.byKey(const ValueKey('learning-back')), findsOneWidget);

    final image = tester.widget<Image>(
      find.byKey(const ValueKey('educational-image-python')),
    );
    expect(image.fit, BoxFit.contain);
  });

  testWidgets('left-edge swipe exits without stealing normal card gestures',
      (tester) async {
    var exits = 0;
    await tester.pumpWidget(MaterialApp(
      home: EdgeBackGesture(
        onBack: () => exits++,
        child: const ColoredBox(color: Colors.blue),
      ),
    ));
    final edge = await tester.startGesture(const Offset(12, 200));
    await edge.moveBy(const Offset(100, 4));
    await edge.up();
    expect(exits, 1);

    final middle = await tester.startGesture(const Offset(80, 200));
    await middle.moveBy(const Offset(150, 0));
    await middle.up();
    expect(exits, 1);
  });

  testWidgets('learning layout remains usable on phone and tablet sizes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Learn(lang: 'bangla')),
      ));
      await tester.pump();
      expect(find.byKey(const ValueKey('learning-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('alphabet-book')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'layout at $size');
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('Arabic learning content keeps RTL text rendering',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Learn(lang: 'arabic')),
    ));
    final arabicWord = tester.widget<Text>(find.text('أَسَد'));
    expect(arabicWord.textDirection, TextDirection.rtl);
    expect(
        find.byKey(const ValueKey('educational-image-lion')), findsOneWidget);
  });

  testWidgets('game feedback appears at the top and can be dismissed',
      (tester) async {
    late BuildContext pageContext;
    addTearDown(GameFeedbackOverlay.dismiss);
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        pageContext = context;
        return const Scaffold(body: SizedBox.expand());
      }),
    ));

    GameFeedbackOverlay.show(
      pageContext,
      const GameFeedback(
        message: 'আবার চেষ্টা করো',
        kind: FeedbackKind.retry,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 360));
    final banner = find.byKey(const ValueKey('game-feedback-banner'));
    expect(banner, findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    final positioned = tester.widget<Positioned>(
      find.ancestor(of: banner, matching: find.byType(Positioned)).first,
    );
    expect(positioned.top, greaterThanOrEqualTo(74));
    expect(positioned.top, lessThan(180));
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(banner);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pump();
    expect(banner, findsNothing);
  });

  testWidgets('new feedback replaces the current banner without stacking',
      (tester) async {
    late BuildContext pageContext;
    addTearDown(GameFeedbackOverlay.dismiss);
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        pageContext = context;
        return const Scaffold(body: SizedBox.expand());
      }),
    ));

    GameFeedbackOverlay.show(
      pageContext,
      const GameFeedback(message: 'প্রথম', kind: FeedbackKind.retry),
    );
    GameFeedbackOverlay.show(
      pageContext,
      const GameFeedback(message: 'দারুণ! ⭐', kind: FeedbackKind.success),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 360));
    expect(find.byKey(const ValueKey('game-feedback-banner')), findsOneWidget);
    expect(find.text('প্রথম'), findsNothing);
    expect(find.text('দারুণ! ⭐'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
  });

  testWidgets('feedback auto-dismisses and honors reduced animation',
      (tester) async {
    late BuildContext pageContext;
    addTearDown(GameFeedbackOverlay.dismiss);
    await tester.pumpWidget(GuideAnimationScope(
      enabled: false,
      child: MaterialApp(
        home: Builder(builder: (context) {
          pageContext = context;
          return const Scaffold(body: SizedBox.expand());
        }),
      ),
    ));
    GameFeedbackOverlay.show(
      pageContext,
      const GameFeedback(
        message: 'তথ্য',
        kind: FeedbackKind.info,
        duration: Duration(milliseconds: 120),
      ),
    );
    await tester.pump();
    final banner = find.byKey(const ValueKey('game-feedback-banner'));
    expect(banner, findsOneWidget);
    expect(
      find.descendant(of: banner, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(banner, findsNothing);
  });

  testWidgets('feedback width is responsive on phone and tablet',
      (tester) async {
    late BuildContext pageContext;
    addTearDown(GameFeedbackOverlay.dismiss);
    for (final size in const [Size(360, 640), Size(800, 1280)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          pageContext = context;
          return const Scaffold(body: SizedBox.expand());
        }),
      ));
      GameFeedbackOverlay.show(
        pageContext,
        const GameFeedback(
          message: 'আবার চেষ্টা করো — তুমি পারবে!',
          kind: FeedbackKind.retry,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 360));
      final width = tester
          .getSize(find.byKey(const ValueKey('game-feedback-banner')))
          .width;
      expect(width, lessThanOrEqualTo(size.width >= 600 ? 420 : 328));
      GameFeedbackOverlay.dismiss();
      await tester.pump();
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('bottom alphabet selection updates the learning card',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Learn(lang: 'english')),
      ),
    );

    expect(find.text('Apple'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('educational-image-apple')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('letter-english-1')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ball'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('educational-image-ball')), findsOneWidget);
  });

  testWidgets('next letter glows and advances with the selected letter',
      (tester) async {
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Learn(lang: 'bangla')),
    ));
    await tester.pump();

    expect(
        find.byKey(const ValueKey('next-letter-cue-bangla-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('next-letter-arrow')), findsOneWidget);
    expect(find.bySemanticsLabel('পরের অক্ষর আ'), findsOneWidget);

    final currentMaterial = tester.widget<Material>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('letter-bangla-0')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(currentMaterial.color, const Color(0xffffcf36));

    final nextTile = find.byKey(const ValueKey('letter-bangla-1'));
    await tester.tap(nextTile);
    await tester.pump(const Duration(milliseconds: 400));
    expect(
        find.byKey(const ValueKey('next-letter-cue-bangla-1')), findsNothing);
    expect(
        find.byKey(const ValueKey('next-letter-cue-bangla-2')), findsOneWidget);
    expect(find.text('আম'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('English and Arabic expose the same next-letter cue',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    for (final language in const ['english', 'arabic']) {
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: Learn(lang: language)),
      ));
      await tester.pump();
      expect(
          find.byKey(ValueKey('next-letter-cue-$language-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('next-letter-arrow')), findsOneWidget);
    }
  });

  testWidgets('last letter points back to the first letter', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Learn(lang: 'english')),
    ));
    await tester.pump();
    final lastLetter = find.byKey(const ValueKey('letter-english-25'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1000));
    await tester.pump(const Duration(milliseconds: 400));
    expect(lastLetter, findsOneWidget);
    await tester.tap(lastLetter);
    await tester.pump();
    expect(find.text('Zebra'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(const ValueKey('alphabet-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, lessThan(2));
    expect(find.byKey(const ValueKey('next-letter-cue-english-0')),
        findsOneWidget);
  });

  testWidgets('reduced animation keeps a static next-letter cue',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    state.animations = false;
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Learn(lang: 'bangla')),
    ));
    await tester.pump();
    final cue = find.byKey(const ValueKey('next-letter-cue-bangla-1'));
    final transformFinder = find.descendant(
      of: cue,
      matching: find.byType(Transform),
    );
    final initialScale = tester
        .widget<Transform>(transformFinder.first)
        .transform
        .getMaxScaleOnAxis();
    await tester.pump(const Duration(milliseconds: 900));
    final laterScale = tester
        .widget<Transform>(transformFinder.first)
        .transform
        .getMaxScaleOnAxis();
    expect(initialScale, 1);
    expect(laterScale, 1);
  });

  testWidgets('rapid next-letter taps record one selection', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Learn(lang: 'english')),
    ));
    final nextLetter = find.byKey(const ValueKey('letter-english-1'));
    await tester.tap(nextLetter);
    await tester.tap(nextLetter);
    await tester.pump(const Duration(milliseconds: 400));
    expect(state.letters, 1);
    expect(find.text('Ball'), findsOneWidget);
  });

  testWidgets('missing educational image uses a neutral labelled fallback',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Photo('not-a-real-id', fallbackLabel: 'সঠিক শব্দ')),
    ));
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    expect(find.text('সঠিক শব্দ'), findsOneWidget);
    expect(find.byKey(const ValueKey('educational-image-cat')), findsNothing);
    expect(find.byKey(const ValueKey('educational-image-dog')), findsNothing);
  });

  testWidgets('left and right swipes navigate learning items', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Learn(lang: 'english')),
      ),
    );
    await tester.fling(
      find.byKey(const ValueKey('learning-card')),
      const Offset(-350, 0),
      900,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ball'), findsOneWidget);
    await tester.fling(
      find.byKey(const ValueKey('learning-card')),
      const Offset(350, 0),
      900,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Apple'), findsOneWidget);
  });

  testWidgets('privacy policy is available offline with the correct contact',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: PrivacyPolicyScreen()),
    );
    expect(find.text('অক্ষর বন্ধু — Privacy Policy'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('shafin@fionetix.com'),
      450,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('shafin@fionetix.com'), findsOneWidget);
    expect(find.text('English summary'), findsOneWidget);
  });
}
