import 'dart:math';

import 'track.dart';

typedef Driven = ({int fromMs, int toMs});

const _windowMs = 60000;
const _minWindowMs = 45000;
const _edgeMs = 180000;

/// Pomalší posun môže byť chôdza s kočíkom, pri ktorej telefón kroky neráta.
const _minMps = 1.5;

/// Chôdza má aspoň jeden krok na meter. Beh má menej, ten spozná [_runStepsPerSecond].
const _minStepsPerM = 0.55;
const _runStepsPerSecond = 2;

/// Úseky záznamu chôdze, na ktorých sa používateľ viezol, napríklad na štvorkolke: otrasy vyrobia
/// kroky, ale na prejdené metre ich je príliš málo.
///
/// Zmerané na 21 skutočných prechádzkach a 5 jazdách s pluhom: chôdza 1,1 až 1,6 kroku na meter, jazda 0,2 až 0,3.
/// Z dĺžky cesty a rýchlosti z GPS platí menšia, lebo skákanie polohy metre pridáva.
List<Driven> drivenOf(Track t) {
  final path = t.path;
  if (t.sport != Sport.walk || t.stepTimes.isEmpty || path.length < 2) return const [];
  final moved = [0.0];
  final measured = [0.0];
  for (var i = 1; i < path.length; i++) {
    final (a, b) = (path[i - 1], path[i]);
    final m = distanceBetween(a, b);
    final (va, vb) = (a.speedMps, b.speedMps);
    moved.add(moved.last + m);
    measured.add(measured.last + (va == null || vb == null ? m : (va + vb) / 2 * (b.timeMs - a.timeMs) / 1000));
  }
  final out = <Driven>[];
  var j = 0;
  for (var i = 0; i < path.length; i++) {
    final from = path[i].timeMs;
    while (j + 1 < path.length && path[j + 1].timeMs <= from + _windowMs) {
      j++;
    }
    final to = path[j].timeMs;
    if (to - from < _minWindowMs) continue;
    final meters = min(moved[j] - moved[i], measured[j] - measured[i]);
    final seconds = (to - from) / 1000;
    final steps = t.stepsBetween(from, to);
    final onFoot = steps >= meters * _minStepsPerM || steps >= _runStepsPerSecond * seconds;
    if (onFoot || meters < _minMps * seconds) continue;
    // Krátke zastavenie medzi dvoma jazdami nie je prechádzka.
    if (out.isNotEmpty && from <= out.last.toMs + _windowMs) {
      out.last = (fromMs: out.last.fromMs, toMs: to);
    } else {
      out.add((fromMs: from, toMs: to));
    }
  }
  if (out.isEmpty) return out;

  bool walked(int i, int j) => t.stepsBetween(path[i].timeMs, path[j].timeMs) >= (moved[j] - moved[i]) * _minStepsPerM;
  int at(int timeMs) => path.indexWhere((p) => p.timeMs == timeMs);
  for (final (n, d) in out.indexed) {
    // Minúta na kraji jazdy môže začínať alebo končiť chôdzou, tá sa vráti.
    var (i, j) = (at(d.fromMs), at(d.toMs));
    while (i + 3 < j && walked(i, i + 3)) {
      i++;
    }
    while (j - 3 > i && walked(j - 3, j)) {
      j--;
    }
    // Krátky zvyšok na kraji záznamu, napríklad čakanie a rozbeh, patrí k jazde, ak ani v ňom kroky na metre nestačia.
    if (n == 0 && path[i].timeMs - path.first.timeMs <= _edgeMs && !walked(0, i)) i = 0;
    if (n == out.length - 1 && path.last.timeMs - path[j].timeMs <= _edgeMs && !walked(j, path.length - 1)) {
      j = path.length - 1;
    }
    out[n] = (fromMs: path[i].timeMs, toMs: path[j].timeMs);
  }
  return out;
}
