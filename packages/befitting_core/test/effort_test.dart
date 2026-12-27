import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

/// Trasa na sever po 5 s so stálym sklonom. Úsek je (sekundy, vodorovne m/s, kroky za minútu).
Track route(List<(int, double, int)> parts, {double slope = 0, String sport = 'WALK', int start = 0, String? kind}) {
  final out = ['S;$start;1;60', 'A;$sport', 'P;$start;10.0;20.0;5;;'];
  var (s, north) = (0, 0.0);
  for (final (seconds, mps, cadence) in parts) {
    for (var i = 1; i <= seconds; i++) {
      north += mps;
      final hPa = 1013.25 * pow(1 - 0.0065 * north * slope / 288.15, 5.255);
      out.add('B;${start + (s + i) * 1000};$hPa');
      if (i % 5 == 0) out.add('P;${start + (s + i) * 1000};${10 + north / 111194.93};20.0;5;;$mps');
    }
    for (var k = 0; k < seconds * cadence ~/ 60; k++) {
      out.add('K;${start + s * 1000 + k * 60000 ~/ cadence};1');
    }
    s += seconds;
  }
  return Track.parse('x', '${out.join('\n')}\nE;${start + s * 1000};${kind ?? 'WALK'};still\n');
}

Track indoor(int minutes, int cadence) => Track.parse(
  'x',
  [
    'S;0;0;60',
    for (var k = 0; k < minutes * cadence; k++) 'K;${k * 60000 ~/ cadence};1',
    'E;${minutes * 60000};INDOOR;still',
  ].join('\n'),
);

void main() {
  test('hranice sú 3 a 6 MET', () {
    const met = 4184 / 60;
    expect([1.9, 2.1, 4.9, 5.1].map((n) => effortRate(n * met)), [0, 1, 1, 2]);
  });

  test('po rovine: pomaly nič, svižne bod, beh dva body za minútu', () {
    expect(route([(600, 0.7, 70)]).effort, 0);
    expect(route([(600, 1.4, 110)]).effort, closeTo(10, 0.1));
    expect(route([(600, 2.8, 165)]).effort, closeTo(20, 0.1));
  });

  test('pomalý výstup do strmého kopca má plný počet', () {
    expect(route([(600, 0.7, 70)], slope: 0.3).effort, closeTo(20, 1.5));
  });

  test('státie nepridá čas ani body', () {
    final t = route([(300, 1.4, 110), (120, 0, 0), (300, 1.4, 110)]);
    expect(t.pace.moving.inSeconds, closeTo(600, 3));
    expect(t.effort, closeTo(10, 0.2));
  });

  test('bez GPS rozhodnú kroky', () {
    expect(indoor(10, 60).effort, 0);
    expect(indoor(10, 110).effort, closeTo(10, 0.1));
    expect(indoor(10, 140).effort, closeTo(20, 0.1));
    expect(indoor(10, 60).pace.moving.inSeconds, closeTo(600, 2));
  });

  test('pohyb pred prvou polohou z GPS sa nestratí', () {
    final late = Track.parse(
      'x',
      [
        'S;0;0;60',
        for (var k = 0; k < 550; k++) 'K;${k * 60000 ~/ 110};1',
        for (var s = 120; s <= 300; s += 5) 'P;${s * 1000};${10 + s * 1.4 / 111194.93};20.0;5;;1.4',
        'E;300000;WALK;still',
      ].join('\n'),
    );
    expect(late.pace.moving.inSeconds, closeTo(300, 2));
    expect(late.effort, closeTo(5, 0.1));
  });

  test('bicykel má bod za minútu v pohybe', () {
    expect(route([(300, 5, 1), (60, 0, 1), (300, 5, 1)], sport: 'BIKE').effort, closeTo(10, 0.3));
  });

  test('obdobia sú kalendárne', () {
    final sunday = DateTime.utc(2026, 12, 27);
    expect(Period.values.map((p) => dayKey(p.startOf(sunday))), ['2026-12-21', '2026-12-01', '2026-01-01']);
    expect(dayKey(Period.week.startOf(DateTime.utc(2027))), '2026-12-28');
  });

  test('súčet ráta len obdobie, kolesá zvlášť a nerozhodnutú trasu vôbec', () {
    int at(int month, int day) => DateTime.utc(2026, month, day, 10).millisecondsSinceEpoch;
    final tracks = [
      route([(600, 1.4, 110)], start: at(12, 27)),
      route([(600, 5, 1)], start: at(12, 21), sport: 'BIKE'),
      route([(600, 1.4, 110)], start: at(12, 20)),
      route([(600, 1.4, 110)], start: at(11, 30)),
      route([(600, 1.4, 110)], start: at(12, 26), kind: 'ASK'),
    ];
    final today = DateTime.utc(2026, 12, 27);
    final week = totalsOf(tracks, Period.week, today);
    expect(week.footM, closeTo(840, 2));
    expect(week.otherM, closeTo(3000, 5));
    expect(week.effort, closeTo(20, 0.2));
    expect(totalsOf(tracks, Period.month, today).footM, closeTo(1680, 4));
    expect(totalsOf(tracks, Period.year, today).footM, closeTo(2520, 6));
    // Minulý týždeň je celý, aj keď sa pozerá z jeho pondelka.
    expect(totalsOf(tracks, Period.week, DateTime.utc(2026, 12, 14)).footM, closeTo(840, 2));
    expect(week.moving.inMinutes, closeTo(20, 1));
    expect(sumOf(const []).ascentM, isNull);
  });
}
