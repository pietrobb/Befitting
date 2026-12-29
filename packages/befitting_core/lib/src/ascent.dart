import 'dart:math';

class PressureSample {
  const PressureSample(this.timeMs, this.hPa);

  final int timeMs;
  final double hPa;
}

class Climb {
  const Climb({required this.ascentM, required this.descentM});

  final double ascentM;
  final double descentM;
}

/// Výška podľa tlaku. Na stúpanie stačí štandardný [p0], záleží len na rozdieloch.
double altitudeM(double hPa, [double p0 = 1013.25]) => 44330 * (1 - pow(hPa / p0, 0.1903).toDouble());

/// Polovica okna, z ktorého sa berie medián. Vo vrecku a vo vetre tlak skáče aj o 10 m za sekundu;
/// pri okne 5 s z toho na skutočnej prechádzke bolo 118 m stúpania namiesto 26 m a pri 30 s malo
/// klesanie o 60 m navyše 35 m stúpania.
const _halfWindowMs = 30000;

/// Menšia zmena výšky podľa barometra sa do stúpania neráta.
const barometerStepM = 3.0;

/// Výška nad začiatkom trasy v metroch pre každú vzorku tlaku: medián z minúty.
///
/// Pri uzavretom okruhu je výška na začiatku a na konci rovnaká, rozdiel je teda zmena počasia
/// a rozpočíta sa rovnomerne. Výškový model, ktorý opraví aj ostatné trasy, zatiaľ nie je.
List<double>? relief(List<PressureSample> samples, {required bool closedLoop}) {
  if (samples.length < 10) return null;
  final heights = _smoothedHeights(samples);
  final t0 = samples.first.timeMs;
  final span = samples.last.timeMs - t0;
  if (span <= 0) return null;

  var drift = 0.0;
  if (closedLoop) {
    final d = heights.last - heights.first;
    // Rýchla zmena počasia je asi 2 hPa, teda 15 m za hodinu. Viac už nie je počasie.
    if (d.abs() <= 5 + 15 * span / 3600000) drift = d;
  }
  return [
    for (var i = 0; i < heights.length; i++) heights[i] - heights.first - drift * (samples[i].timeMs - t0) / span,
  ];
}

/// Stúpanie a klesanie z výšok [relief], započíta sa až zmena aspoň [step] metrov.
Climb climb(List<double> relief, {double step = barometerStepM}) {
  var up = 0.0;
  var down = 0.0;
  var ref = relief.first;
  for (final h in relief.skip(1)) {
    if ((h - ref).abs() < step) continue;
    h > ref ? up += h - ref : down += ref - h;
    ref = h;
  }
  return Climb(ascentM: up, descentM: down);
}

List<double> _smoothedHeights(List<PressureSample> s) {
  final out = <double>[];
  var from = 0;
  var to = 0;
  for (final p in s) {
    while (s[from].timeMs < p.timeMs - _halfWindowMs) {
      from++;
    }
    while (to < s.length && s[to].timeMs <= p.timeMs + _halfWindowMs) {
      to++;
    }
    final window = [for (var i = from; i < to; i++) s[i].hPa]..sort();
    out.add(altitudeM(window[window.length ~/ 2]));
  }
  return out;
}
