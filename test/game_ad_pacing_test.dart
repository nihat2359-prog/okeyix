import 'package:flutter_test/flutter_test.dart';
import 'package:okeyix/core/game_ad_pacing.dart';

void main() {
  final now = DateTime(2026, 12, 6, 12);
  test('two rounds at the same table qualify without two lobby visits', () {
    final pacing = GameAdPacing()..record('table:1');
    expect(pacing.eligible('table:1', now, null), isFalse);
    pacing.record('table:1');
    expect(pacing.eligible('table:1', now, null), isFalse);
    pacing.record('table:2');
    expect(pacing.eligible('table:2', now, null), isTrue);
    expect(pacing.eligible('spectator:1', now, null), isFalse);
  });
  test(
    'no inventory and cooldown preserve eligibility; a shown ad consumes it',
    () {
      final pacing = GameAdPacing()
        ..record('table:1')
        ..record('table:2');
      expect(
        pacing.eligible(
          'table:2',
          now,
          now.subtract(const Duration(minutes: 2)),
        ),
        isFalse,
      );
      expect(
        pacing.eligible(
          'table:2',
          now,
          now.subtract(const Duration(minutes: 3)),
        ),
        isTrue,
      );
      expect(pacing.eligible('table:2', now, null), isTrue);
      pacing.didShow();
      expect(pacing.eligible('table:2', now, null), isFalse);
      pacing.record('table:3');
      expect(pacing.eligible('table:3', now, null), isFalse);
      pacing.record('table:4');
      expect(pacing.eligible('table:4', now, null), isTrue);
    },
  );
}
