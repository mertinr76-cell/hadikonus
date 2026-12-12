import 'package:flutter_test/flutter_test.dart';
import 'package:hadikonus/features/mall/data/svip_models.dart';

void main() {
  group('svipLevelForPoints', () {
    test('below first tier is 0', () {
      expect(svipLevelForPoints(0), 0);
      expect(svipLevelForPoints(49999), 0);
    });

    test('hits SVIP1 at 50k', () {
      expect(svipLevelForPoints(50000), 1);
    });

    test('hits SVIP2 near Falla-like jump', () {
      // Falla SS: ~66300 → SVIP1, +183700 ≈ 250k → SVIP2
      expect(svipLevelForPoints(249999), 1);
      expect(svipLevelForPoints(250000), 2);
    });

    test('max is 10', () {
      expect(svipLevelForPoints(80000000), 10);
      expect(svipLevelForPoints(999999999), 10);
    });
  });

  group('svipProgress', () {
    test('progress toward next tier', () {
      final p = svipProgress(150000);
      expect(p.remaining, 100000);
      expect(p.progress, greaterThan(0));
      expect(p.progress, lessThan(1));
    });

    test('max level is full', () {
      final p = svipProgress(90000000);
      expect(p.remaining, 0);
      expect(p.progress, 1);
    });
  });

  test('perks unlock with level', () {
    expect(svipPerksForLevel(0), isEmpty);
    expect(svipPerksForLevel(1), isNotEmpty);
    expect(
      svipPerksForLevel(10).length,
      greaterThan(svipPerksForLevel(1).length),
    );
  });
}
