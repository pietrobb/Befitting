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

/// Stúpanie a klesanie z barometra: medián z 5 sekúnd, započíta sa až zmena aspoň 2 m.
///
/// Pri uzavretom okruhu je výška na začiatku a na konci rovnaká, rozdiel je teda zmena počasia
/// a rozpočíta sa rovnomerne. Výškový model, ktorý opraví aj ostatné trasy, zatiaľ nie je.
Climb? climb(List<PressureSample> samples, {required bool closedLoop}) {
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

  var up = 0.0;
  var down = 0.0;
  var ref = heights.first;
  for (var i = 1; i < heights.length; i++) {
    final h = heights[i] - drift * (samples[i].timeMs - t0) / span;
    if ((h - ref).abs() < 2) continue;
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
    while (s[from].timeMs < p.timeMs - 2500) {
      from++;
    }
    while (to < s.length && s[to].timeMs <= p.timeMs + 2500) {
      to++;
    }
    final window = [for (var i = from; i < to; i++) s[i].hPa]..sort();
    out.add(altitudeM(window[window.length ~/ 2]));
  }
  return out;
}
