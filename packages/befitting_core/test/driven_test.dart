import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

import 'pace_test.dart' show route;

void main() {
  test('pluhovanie na štvorkolke sa neráta, hoci otrasy robia kroky', () {
    final t = route([(300, 2.5, 40)]);
    expect(t.riding.inSeconds, closeTo(300, 5));
    expect((t.distanceM, t.steps, t.energyKcal(80), t.effort, t.moving), (0, 0, 0, 0, Duration.zero));
    expect(t.mostlyRide, isTrue);
    expect((t.pace.topMps, t.pace.movingMps), (null, null));
  });

  test('z prechádzky sa odráta len jazda', () {
    final t = route([(300, 1.3, 110), (180, 4, 50), (300, 1.3, 110)]);
    expect(t.riding.inSeconds, closeTo(180, 45));
    expect(t.distanceM, closeTo(2 * 300 * 1.3, 60));
    expect(t.steps, closeTo(1100, 60));
    expect(t.moving + t.pace.standing + t.riding, t.duration);
    expect(t.mostlyRide, isFalse);
    expect(t.pace.movingMps, closeTo(1.3, 0.2));
    final saved = Track.saved('x', t.toJson(), () => throw StateError('body netreba'));
    expect((saved.riding, saved.mostlyRide), (t.riding, false));
  });

  test('kopec vyvezený na štvorkolke nie je stúpanie', () {
    String pressure(int s) => 'B;${s * 1000};${1000 - (s.clamp(300, 600) - 300) * 0.02}';
    final lines = [
      'S;0;1;60',
      for (var s = 0; s <= 900; s += 5) ...[
        'P;${s * 1000};${10 + (s < 300
                    ? s * 1.3
                    : s < 600
                    ? 390 + (s - 300) * 4
                    : 1590 + (s - 600) * 1.3) / 111194.93};20.0;5;;${s >= 300 && s < 600 ? 4 : 1.3}',
        pressure(s),
        'K;${s * 1000};${s >= 300 && s < 600 ? 3 : 9}',
      ],
      'E;900000;WALK;still',
    ];
    final t = Track.parse('x', lines.join('\n'));
    expect(t.climbing!.ascentM, lessThan(10));
    expect(t.distanceM, closeTo(780, 120));
  });

  test('chôdza, beh, kočík bez krokov a bicykel jazdou nie sú', () {
    for (final t in [
      route([(600, 1.9, 125)]),
      route([(600, 3, 160)]),
      route([(600, 5, 174)]),
      route([(600, 1.3, 1)]),
      route([(600, 6, 1)], sport: 'BIKE'),
    ]) {
      expect(t.driven, isEmpty);
    }
  });

  test('skákanie polohy pri pomalej chôdzi nie je jazda', () {
    final lines = [
      'S;0;1;60',
      for (var s = 0; s <= 600; s += 5) ...[
        'P;${s * 1000};${10 + (s * 0.7 + (s % 10 == 0 ? 15 : 0)) / 111194.93};20.0;20;;0.7',
        'K;${s * 1000};4',
      ],
      'E;600000;WALK;still',
    ];
    expect(Track.parse('x', lines.join('\n')).driven, isEmpty);
  });
}
