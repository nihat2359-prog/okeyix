import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okeyix/ui/game_banner.dart';

void main() {
  test('short landscape screens keep all their height for the game', () {
    expect(gameBannerFits(const MediaQueryData(size: Size(640, 360))), isFalse);
    expect(gameBannerFits(const MediaQueryData(size: Size(812, 375))), isFalse);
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
      isFalse,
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
}
