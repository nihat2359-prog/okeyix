import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okeyix/ui/game_banner.dart';
import 'package:okeyix/ui/game_waiting_panel.dart';

void main() {
  test('landscape phones have room for a fixed banner', () {
    expect(gameBannerFits(const MediaQueryData(size: Size(640, 360))), isTrue);
    expect(gameBannerFits(const MediaQueryData(size: Size(812, 375))), isTrue);
    expect(gameBannerFits(const MediaQueryData(size: Size(568, 320))), isFalse);
    expect(
      gameBannerFits(
        const MediaQueryData(
          size: Size(852, 393),
          padding: EdgeInsets.fromLTRB(59, 0, 59, 21),
        ),
      ),
      isTrue,
    );
  });
  test('banner respects safe areas and keyboard', () {
    expect(gameBannerFits(const MediaQueryData(size: Size(932, 430))), isTrue);
    expect(
      gameBannerFits(
        const MediaQueryData(
          size: Size(932, 430),
          padding: EdgeInsets.only(bottom: 24),
        ),
      ),
      isTrue,
    );
    expect(
      gameBannerFits(
        const MediaQueryData(
          size: Size(932, 430),
          viewInsets: EdgeInsets.only(bottom: 100),
        ),
      ),
      isFalse,
    );
    expect(gameBannerFits(const MediaQueryData(size: Size(430, 932))), isFalse);
  });

  for (final size in [
    const Size(640, 360),
    const Size(852, 393),
    const Size(932, 430),
  ]) {
    testWidgets('banner and table controls remain separate at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: const EdgeInsets.fromLTRB(44, 0, 44, 21),
            ),
            child: Scaffold(
              bottomNavigationBar: const SafeArea(
                top: false,
                child: SizedBox(
                  height: 58,
                  child: Center(
                    child: SizedBox(
                      key: ValueKey('ad'),
                      width: 320,
                      height: 50,
                    ),
                  ),
                ),
              ),
              body: GameTableViewport(
                child: Stack(
                  children: [
                    const GameWaitingPanel(
                      players: 1,
                      capacity: 2,
                      countdown: 0,
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: ElevatedButton(
                        key: const ValueKey('action'),
                        onPressed: () => taps++,
                        child: const Text('Oyna'),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 50,
                      child: IconButton(
                        key: const ValueKey('exit'),
                        onPressed: () => taps++,
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final ad = tester.getRect(find.byKey(const ValueKey('ad')));
      expect(ad.size, const Size(320, 50));
      for (final key in ['action', 'exit']) {
        final control = tester.getRect(find.byKey(ValueKey(key)));
        expect(control.top, greaterThanOrEqualTo(0));
        expect(control.bottom, lessThanOrEqualTo(ad.top));
        expect(control.right, lessThanOrEqualTo(size.width));
        await tester.tap(find.byKey(ValueKey(key)));
      }
      expect(taps, 2);
    });
  }
}
