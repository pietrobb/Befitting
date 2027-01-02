import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

/// Trasa na sever po 5 s. Úsek je (sekundy, rýchlosť m/s, kroky za minútu).
Track route(List<(int, double, int)> parts, {String sport = 'WALK', bool doppler = true}) {
  final out = ['S;0;1;60', 'A;$sport', 'P;0;10.0;20.0;5;;${doppler ? parts.first.$2 : ''}'];
  var (s, north) = (0, 0.0);
  for (final (seconds, mps, cadence) in parts) {
    for (var i = 5; i <= seconds; i += 5) {
      north += mps * 5;
      out.add('P;${(s + i) * 1000};${10 + north / 111194.93};20.0;5;;${doppler ? mps : ''}');
    }
    for (var k = 0; k < seconds * cadence ~/ 60; k++) {
      out.add('K;${s * 1000 + k * 60000 ~/ cadence};1');
    }
    s += seconds;
  }
  return Track.parse('x', '${out.join('\n')}\nE;${s * 1000};WALK;still\n');
}

void main() {
  test('chôdza, zastávka a beh', () {
    final p = route([(120, 1.3, 110), (30, 0, 0), (60, 3, 165), (60, 1.3, 110)]).pace;
    expect(p.topMps, 3);
    expect(p.stops, hasLength(1));
    expect(p.standing.inSeconds, closeTo(30, 2));
    expect(p.runs.where((r) => r.band == Band.fast), hasLength(1));
    expect(p.time[Band.fast]!.inSeconds, closeTo(60, 10));
    expect(p.moving + p.standing, const Duration(seconds: 270));
    expect(p.movingMps, closeTo((180 * 1.3 + 60 * 3) / 240, 0.05));
  });

  test('úseky na seba nadväzujú a pokryjú celú trasu', () {
    final t = route([(60, 1.3, 110), (60, 3, 165), (60, 1.3, 110)]);
    final runs = t.pace.runs;
    expect(runs.map((r) => r.band), [Band.medium, Band.fast, Band.medium]);
    for (var i = 1; i < runs.length; i++) {
      expect(runs[i].points.first, same(runs[i - 1].points.last));
    }
    expect(runs.fold(1, (n, r) => n + r.points.length - 1), t.path.length);
  });

  test('jeden skok rýchlosti nie je rekord', () {
    expect(route([(60, 1.3, 110), (5, 9, 110), (60, 1.3, 110)]).pace.topMps, 1.3);
  });

  test('pomalý beh spoznajú kroky', () {
    expect(route([(60, 1.8, 160)]).pace.runs.single.band, Band.fast);
  });

  test('bez rýchlosti z GPS sa ráta z polohy', () {
    expect(route([(60, 1.3, 110)], doppler: false).pace.topMps, closeTo(1.3, 0.01));
  });

  test('chýbajúce kroky počas jazdy na mieste nie sú zastávka', () {
    expect(route([(60, 1.3, 110), (60, 1.3, 1), (60, 1.3, 110)]).pace.stops, isEmpty);
  });

  test('státie po príchode nie je zastávka', () {
    expect(route([(60, 1.3, 110), (60, 0, 0)]).pace.stops, isEmpty);
    expect(route([(60, 5, 1), (60, 0, 1)], sport: 'BIKE').pace.stops, isEmpty);
  });

  test('každá sekunda záznamu je buď tempo, alebo státie', () {
    // Ako skutočná prechádzka: pred domom sa stojí, GPS nabehne neskoro a stíchne pred koncom.
    final t = Track.parse(
      'x',
      [
        'S;0;0;60',
        for (var k = 0; k <= 20; k++) 'K;${k * 500};1', // 10 s chôdze, potom 50 s státia
        for (var k = 0; k <= 480; k++) 'K;${60000 + k * 500};1', // chôdza od 60. do 300. s
        for (var k = 0; k <= 60; k++) 'K;${350000 + k * 500};1', // 50 s státia, chôdza do 380. s
        for (var s = 100; s <= 330; s += 5)
          'P;${s * 1000};${10 + (s < 300 ? s : 300) * 1.4 / 111194.93};20.0;5;;${s < 300 ? 1.4 : 0.0}',
        'E;380000;WALK;still',
      ].join('\n'),
    );
    final p = t.pace;
    expect(p.moving.inSeconds, closeTo(10 + 240 + 30, 1));
    expect(p.standing.inSeconds, closeTo(100, 1));
    expect(p.moving + p.standing, t.duration);
    expect(p.time.values.reduce((a, b) => a + b), p.moving);
    expect(p.stops, hasLength(1)); // čakanie pred prvou polohou nie je zastávka na trase
    expect(p.movingMps! * 3.6, closeTo(5.04, 0.1));
  });

  test('státie po príchode sa neráta do pohybu', () {
    expect(route([(60, 1.3, 110), (60, 0, 0)]).pace.standing.inSeconds, closeTo(60, 2));
    expect(route([(60, 5, 1), (60, 0, 1)], sport: 'BIKE').pace.standing.inSeconds, closeTo(60, 6));
  });

  test('na bicykli je čas bez GPS neznámy, nie státie', () {
    final p = Track.parse(
      'x',
      [
        'S;0;1;60',
        'A;BIKE',
        for (var s = 30; s <= 90; s += 5) 'P;${s * 1000};${10 + s * 5 / 111194.93};20.0;5;;5',
        'E;90000;WALK;user',
      ].join('\n'),
    ).pace;
    expect((p.moving.inSeconds, p.standing.inSeconds, p.unmeasured.inSeconds), (60, 0, 30));
  });

  test('bicykel má vlastné hranice a zastávku podľa GPS', () {
    final p = route([(60, 2, 1), (60, 4, 1), (30, 0, 1), (60, 7, 1)], sport: 'BIKE').pace;
    expect(p.stops, hasLength(1));
    expect({for (final r in p.runs) r.band}, {Band.slow, Band.medium, Band.fast});
  });

  test('bez trasy nie je ani tempo', () {
    final p = Track.parse('x', 'S;0;0;60\nK;5000;7\nE;60000;INDOOR;still\n').pace;
    expect((p.topMps, p.movingMps, p.stops.length, p.runs.length), (null, null, 0, 0));
  });
}
