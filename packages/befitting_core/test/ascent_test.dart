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

void main() {
  test('vzorec výšky', () {
    expect(altitudeM(1013.25), closeTo(0, 0.001));
    expect(altitudeM(pressureAt(500)), closeTo(500, 0.001));
  });

  test('sto metrov hore a dole', () {
    final c = climb(record(3600, hill), closedLoop: false)!;
    expect(c.ascentM, closeTo(100, 2));
    expect(c.descentM, closeTo(100, 2));
  });

  test('šum na rovine nevyrobí kopce', () {
    final c = climb(record(3600, (_) => 300, noise: 0.04), closedLoop: false)!;
    expect(c.ascentM, 0);
    expect(c.descentM, 0);
  });

  test('kopec so šumom splní T10: najviac 10 %', () {
    final c = climb(record(3600, hill, noise: 0.04), closedLoop: false)!;
    expect(c.ascentM, closeTo(100, 10));
  });

  test('pri okruhu sa zmena počasia opraví', () {
    final samples = record(3600, hill, weather: 1); // asi 8,5 m
    final raw = climb(samples, closedLoop: false)!;
    final fixed = climb(samples, closedLoop: true)!;
    expect((raw.descentM - raw.ascentM).abs(), greaterThan(6));
    expect(fixed.ascentM, closeTo(100, 2));
    expect(fixed.descentM, closeTo(100, 2));
  });

  test('nezmyselne veľký rozdiel na okruhu sa za počasie nepovažuje', () {
    final c = climb(record(3600, (p) => 300 + 60 * p), closedLoop: true)!;
    expect(c.ascentM, closeTo(60, 2));
  });

  test('jednotlivý výpadok senzora odfiltruje medián', () {
    final s = record(600, (_) => 300);
    s[300] = PressureSample(s[300].timeMs, 700);
    expect(climb(s, closedLoop: false)!.ascentM, 0);
  });

  test('pár vzoriek nestačí', () {
    expect(climb(record(3, hill), closedLoop: false), isNull);
  });
}
