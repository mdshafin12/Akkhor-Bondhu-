import 'package:akkhor_bondhu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:math';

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

  test('word games use explicit grapheme arrays', () {
    expect(wordGameBangla.length, greaterThanOrEqualTo(10));
    expect(wordGameEnglish.length, greaterThanOrEqualTo(10));
    expect(wordGameBangla.every((item) => item.parts.isNotEmpty), isTrue);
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

  test('guided stroke catalog covers representative languages', () {
    expect(letterStrokeLessons['bangla-অ']?.strokes, isNotEmpty);
    expect(letterStrokeLessons['bangla-আ']?.strokes, isNotEmpty);
    expect(letterStrokeLessons['bangla-ক']?.strokes, isNotEmpty);
    expect(letterStrokeLessons['english-A']?.strokes, isNotEmpty);
    expect(letterStrokeLessons['english-B']?.strokes, isNotEmpty);
    expect(letterStrokeLessons['arabic-ا']?.strokes, isNotEmpty);
    expect(letterStrokeLessons['arabic-ب']?.strokes, isNotEmpty);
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

  testWidgets('trace lesson demonstrates before accepting input',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: Trace()),
    ));
    expect(find.byKey(const ValueKey('trace-canvas')), findsOneWidget);
    expect(find.text('আগে দেখো'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    expect(find.text('শেষ করেছি'), findsOneWidget);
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
}
