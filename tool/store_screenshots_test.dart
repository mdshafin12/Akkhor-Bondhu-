import 'package:akkhor_bondhu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture Google Play phone screenshots', (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'sound': false,
      'music': false,
      'animations': false,
      'stars': 125,
      'xp': 40,
    });
    final state = AppState();
    await state.load();
    state.animations = false;
    await (FontLoader('AkkhorBengali')
          ..addFont(rootBundle.load('assets/fonts/NotoSansBengali.ttf')))
        .load();
    await (FontLoader('AkkhorArabic')
          ..addFont(rootBundle.load('assets/fonts/NotoSansArabic.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();

    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 1920);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final captures = <(String, Widget)>[
      ('01-home.png', const Home()),
      ('02-bangla-learning.png', const Learn(lang: 'bangla')),
      ('03-arabic-learning.png', const Learn(lang: 'arabic')),
      ('04-number-world.png', const Numbers()),
      ('05-picture-game.png', const Quiz()),
      ('06-build-a-word.png', const Word()),
      ('07-tracing.png', const Trace()),
      ('08-rewards-profile.png', const Rewards()),
    ];

    for (final capture in captures) {
      final boundaryKey = ValueKey('capture-${capture.$1}');
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                useMaterial3: true,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xff0ca9ea),
                ),
                fontFamily: 'AkkhorBengali',
                fontFamilyFallback: const ['AkkhorArabic'],
              ),
              home: Scaffold(body: capture.$2),
            ),
          ),
        ),
      );
      await tester.pump();
      final context = tester.element(find.byKey(boundaryKey));
      final providers = <ImageProvider<Object>>{
        const AssetImage('assets/images/guide/tiger_guide.png'),
        const AssetImage('assets/images/mascot.png'),
        ...find.byType(Image).evaluate().map(
              (element) => (element.widget as Image).image,
            ),
      };
      for (final provider in providers) {
        await tester.runAsync(() => precacheImage(provider, context));
      }
      await tester.pump(const Duration(milliseconds: 900));
      await expectLater(
        find.byKey(boundaryKey),
        matchesGoldenFile('../play_store/graphics/screenshots/${capture.$1}'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
}
