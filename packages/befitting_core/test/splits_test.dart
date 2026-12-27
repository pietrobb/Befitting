import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

/// Na sever po 5 s, časti sú (sekundy, m/s), stúpa sa so sklonom [slope].
Track route(List<(int, double)> parts, {double? slope}) {
  final out = ['S;0;1;60', 'P;0;10.0;20.0;5;;'];
  var (s, north) = (0, 0.0);
  for (final (seconds, mps) in parts) {
    for (var i = 1; i <= seconds; i++) {
      s++;
      north += mps;
      if (slope != null) out.add('B;${s * 1000};${1013.25 * pow(1 - 0.0065 * north * slope / 288.15, 5.255)}');
      if (s % 5 == 0) out.add('P;${s * 1000};${10 + north / 111194.93};20.0;5;;$mps');
    }
  }
  return Track.parse('x', '${out.join('\n')}\nE;${s * 1000};WALK;still\n');
}

void main() {
  test('kilometre majú vlastný čas a zvyšok je kratší', () {
    final splits = splitsOf(route([(500, 2), (1000, 1), (200, 2)])); // 1000 m, 1000 m, 400 m
    expect(splits.map((s) => s.meters.round()), [1000, 1000, 400]);
    expect(splits[0].moving.inSeconds, closeTo(500, 15));
    expect(splits[1].moving.inSeconds, closeTo(1000, 20));
    expect(splits[2].moving.inSeconds, closeTo(200, 15));
    expect(splits.first.riseM, isNull);
  });

  test('súčet kilometrov dá celú trasu a celý čas', () {
    final t = route([(1600, 1.5)], slope: 0.05);
    final splits = splitsOf(t);
    expect(splits.fold(0.0, (s, x) => s + x.meters), closeTo(t.distanceM, 1e-6));
    expect(splits.fold(0, (s, x) => s + x.moving.inSeconds), closeTo(1600, 3));
    expect(splits.first.riseM, closeTo(50, 4));
  });

  test('státie sa do času kilometra neráta', () {
    final splits = splitsOf(route([(300, 2), (120, 0), (300, 2)]));
    expect(splits.first.moving.inSeconds, closeTo(500, 20));
  });

  test('krátka trasa sa nedelí a pár metrov navyše nie je kilometer', () {
    expect(splitsOf(route([(400, 2)])), isEmpty);
    expect(splitsOf(route([(510, 2)])), hasLength(1));
  });
}
