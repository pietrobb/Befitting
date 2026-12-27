import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

/// Priama trasa na sever, bod každých [stepM] metrov a 10 sekúnd, tlak každú sekundu.
Track walk({required double meters, double stepM = 12.5, double Function(double m)? height}) {
  const start = 1700000000000;
  final n = (meters / stepM).round();
  final lines = ['S;$start;0;60'];
  for (var i = 0; i <= n; i++) {
    final lat = 45 + i * stepM / 6371000 * 180 / pi;
    lines.add('P;${start + i * 10000};$lat;10;5;0;0');
  }
  if (height != null) {
    for (var s = 0; s <= n * 10; s++) {
      final h = height(s / 10 * stepM);
      lines.add('B;${start + s * 1000};${1013.25 * pow(1 - h / 44330, 1 / 0.1903)}');
    }
  }
  lines.add('E;${start + n * 10000};WALK;test');
  return Track.parse('t', lines.join('\n'));
}

void main() {
  test('T4 rovina: 100 kg, 5 km', () {
    expect(walkingKcal(100, [(meters: 5000, slope: 0)]), closeTo(299, 1));
  });

  test('T5 kopec: 2,5 km hore a 2,5 km dole, sklon 8 %', () {
    expect(walkingKcal(100, [(meters: 2500, slope: 0.08), (meters: 2500, slope: -0.08)]), closeTo(338, 1));
  });

  test('príklad zo špecifikácie: sklon 15 % a zvyšok rovina', () {
    const up = 200 / 0.15;
    final kcal = walkingKcal(100, [
      (meters: up, slope: 0.15),
      (meters: up, slope: -0.15),
      (meters: 5000 - 2 * up, slope: 0),
    ]);
    expect(kcal, closeTo(371, 1));
  });

  test('sklon sa oreže na rozsah merania', () {
    expect(walkingCost(2), walkingCost(0.45));
    expect(walkingCost(-2), walkingCost(-0.45));
  });

  group('energia zaznamenanej trasy', () {
    test('úseky dajú spolu presne dĺžku trasy a majú 20 až 50 m', () {
      final t = walk(meters: 1000);
      expect(t.segments.fold(0.0, (s, e) => s + e.meters), closeTo(t.distanceM, 1e-6));
      expect(t.segments.take(t.segments.length - 1).map((s) => s.meters), everyElement(inInclusiveRange(20, 50)));
    });

    test('rovina bez barometra sa ráta ako rovina', () {
      final t = walk(meters: 5000);
      expect(t.heights, isNull);
      expect(t.energyKcal(100), closeTo(299, 1));
    });

    test('kopec z barometra dá to isté ako T5', () {
      final t = walk(meters: 5000, height: (m) => 200 - (m - 2500).abs() * 0.08);
      expect(t.energyKcal(100), closeTo(338, 2));
    });

    test('dvojnásobná hmotnosť, dvojnásobná energia', () {
      final t = walk(meters: 1000);
      expect(t.energyKcal(100), closeTo(2 * t.energyKcal(50), 1e-9));
    });

    test('trasa bez bodov nemá energiu', () {
      expect(Track.parse('t', 'S;1;0;60\nE;2;WALK;x').energyKcal(100), 0);
    });
  });
}
