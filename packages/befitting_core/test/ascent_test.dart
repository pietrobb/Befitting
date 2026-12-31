import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

double pressureAt(double h, [double p0 = 1013.25]) => p0 * pow(1 - h / 44330, 1 / 0.1903);

/// Tlak raz za sekundu pre výškový profil [h], so šumom a posunom počasia v hPa za celú trasu.
List<PressureSample> record(int seconds, double Function(double part) h, {double noise = 0, double weather = 0}) {
  final r = Random(1);
  double gauss() => sqrt(-2 * log(1 - r.nextDouble())) * cos(2 * pi * r.nextDouble());
  return [
    for (var s = 0; s <= seconds; s++)
      PressureSample(s * 1000, pressureAt(h(s / seconds)) + gauss() * noise + weather * s / seconds),
  ];
}

double hill(double part) => 300 + 100 * (1 - (2 * part - 1).abs());

Climb? climbOf(List<PressureSample> samples, {required bool closedLoop}) {
  final h = relief(samples, closedLoop: closedLoop);
  return h == null ? null : climb(h);
}

void main() {
  test('výškový profil začína na nule a vrchol je v polovici', () {
    final h = relief(record(3600, hill, weather: 1), closedLoop: true)!;
    expect(h, hasLength(3601));
    expect(h.first, 0);
    expect(h[1800], closeTo(100, 2));
    expect(h.last, closeTo(0, 0.5));
  });

  test('vzorec výšky', () {
    expect(altitudeM(1013.25), closeTo(0, 0.001));
    expect(altitudeM(pressureAt(500)), closeTo(500, 0.001));
  });

  test('sto metrov hore a dole', () {
    // Vyhladenie zreže vrchol a zmena pod 3 m sa nepočíta, preto chýba asi 4 %.
    final c = climbOf(record(3600, hill), closedLoop: false)!;
    expect(c.ascentM, closeTo(100, 4));
    expect(c.descentM, closeTo(100, 4));
  });

  test('šum na rovine nevyrobí kopce', () {
    final c = climbOf(record(3600, (_) => 300, noise: 0.04), closedLoop: false)!;
    expect(c.ascentM, 0);
    expect(c.descentM, 0);
  });

  test('telefón vo vrecku pri chôdzi: údolie hlboké 26 m nemá stovku metrov stúpania', () {
    // Šum ako na skutočnej prechádzke 27. 12. 2026.
    final c = climbOf(record(660, (p) => 300 - 26 * (1 - (2 * p - 1).abs()), noise: 0.35), closedLoop: true)!;
    expect(c.ascentM, closeTo(26, 6));
    expect(c.descentM, closeTo(26, 6));
  });

  test('klesanie vo vetre nevyrobí stúpanie', () {
    // Ako na skutočnej prechádzke 29. 12. 2026: každú minútu poryv, v ktorom telefón 20 s ukazuje o 10 m nižšie.
    final s = [
      for (final p in record(720, (p) => 300 - 60 * p))
        PressureSample(p.timeMs, p.hPa + (p.timeMs ~/ 20000 % 3 == 1 ? 1.2 : 0)),
    ];
    final c = climbOf(s, closedLoop: false)!;
    expect(c.ascentM, lessThan(10));
    expect(c.descentM, closeTo(60, 10));
  });

  test('kopec so šumom splní T10: najviac 10 %', () {
    final c = climbOf(record(3600, hill, noise: 0.04), closedLoop: false)!;
    expect(c.ascentM, closeTo(100, 10));
  });

  test('pri okruhu sa zmena počasia opraví', () {
    final samples = record(3600, hill, weather: 1); // asi 8,5 m
    final raw = climbOf(samples, closedLoop: false)!;
    final fixed = climbOf(samples, closedLoop: true)!;
    expect((raw.descentM - raw.ascentM).abs(), greaterThan(6));
    expect(fixed.ascentM, closeTo(100, 3));
    expect(fixed.descentM, closeTo(100, 3));
  });

  test('nezmyselne veľký rozdiel na okruhu sa za počasie nepovažuje', () {
    final c = climbOf(record(3600, (p) => 300 + 60 * p), closedLoop: true)!;
    expect(c.ascentM, closeTo(60, 3));
  });

  test('jednotlivý výpadok senzora odfiltruje medián', () {
    final s = record(600, (_) => 300);
    s[300] = PressureSample(s[300].timeMs, 700);
    expect(climbOf(s, closedLoop: false)!.ascentM, 0);
  });

  test('pár vzoriek nestačí', () {
    expect(climbOf(record(3, hill), closedLoop: false), isNull);
  });
}
