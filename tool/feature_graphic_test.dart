import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('render exact Bengali Google Play feature graphic',
      (tester) async {
    await (FontLoader('AkkhorBengali')
          ..addFont(rootBundle.load('assets/fonts/NotoSansBengali.ttf')))
        .load();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 500);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final background = MemoryImage(
      File('play_store/graphics/source/feature-background.png')
          .readAsBytesSync(),
    );
    final captureKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 1024,
            height: 500,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image(image: background, fit: BoxFit.cover),
                Positioned(
                  left: 54,
                  top: 103,
                  width: 531,
                  height: 292,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xfffffbe1).withValues(alpha: .94),
                      borderRadius: BorderRadius.circular(42),
                      border: Border.all(
                        color: const Color(0xffffc12d),
                        width: 7,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x42000000),
                          blurRadius: 16,
                          offset: Offset(4, 8),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'অক্ষর বন্ধু',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: 'AkkhorBengali',
                          fontSize: 88,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          color: Color(0xffdb3e38),
                          shadows: [
                            Shadow(
                              color: Color(0x553c1c10),
                              offset: Offset(3, 5),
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
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 700)),
    );
    await tester.pump();
    await expectLater(
      find.byKey(captureKey),
      matchesGoldenFile(
        '../play_store/graphics/feature-graphic-1024x500.png',
      ),
    );
  });
}
