import 'dart:math';

import 'track.dart';

/// Napraví úseky, kde telefón stratil GPS a polohu len odhadoval podľa krokov a kompasu.
///
/// Taký odhad drží tvar cesty, ale pomaly sa stáča nabok. Keď sa GPS vráti, trasa by skočila aj o 100 m.
/// Úsek sa preto natočí a natiahne tak, aby sa skončil tam, kde GPS polohu znova našla.
/// Android odhad nijako neoznačí, prezradí ho presnosť, ktorá sa bod po bode plynule zhoršuje.
List<TrackPoint> straightenGuesses(List<TrackPoint> points) {
  final out = [...points];
  var a = 0;
  for (var i = 1; i <= points.length; i++) {
    if (i < points.length && _fading(points[i - 1], points[i])) continue;
    if (i - a >= _minPoints) _straighten(points, out, a, i - 1);
    a = i;
  }
  return out;
}

const _minPoints = 6;

/// Menší rozdiel je bežné chvenie GPS.
const _minErrorM = 20.0;

bool _fading(TrackPoint a, TrackPoint b) {
  final worse = b.accuracyM - a.accuracyM;
  return worse > 0 && worse < 0.75;
}

void _straighten(List<TrackPoint> points, List<TrackPoint> out, int a, int b) {
  final next = points.indexWhere((p) => p.accuracyM <= Track.maxAccuracyM, b + 1);
  if (next < 0) return;
  final origin = points[a];
  final perLon = _perDegree * cos(origin.lat * pi / 180);
  Point<double> flat(int i) => Point((points[i].lon - origin.lon) * perLon, (points[i].lat - origin.lat) * _perDegree);
  void move(int i, Point<double> to) {
    final p = points[i];
    out[i] = TrackPoint(p.timeMs, origin.lat + to.y / _perDegree, origin.lon + to.x / perLon, p.accuracyM, p.speedMps);
  }

  final guess = [for (var i = a; i <= b; i++) flat(i)];
  final found = flat(next);
  // Kam by odhad došiel do chvíle, keď sa GPS vrátila.
  final ago = points[b].timeMs - points[b - 3].timeMs;
  if (ago <= 0) return;
  final ahead = (guess.last - guess[guess.length - 4]) * ((points[next].timeMs - points[b].timeMs) / ago);
  final end = guess.last + ahead;
  final walked = <double>[0];
  for (var i = 1; i < guess.length; i++) {
    walked.add(walked.last + guess[i].distanceTo(guess[i - 1]));
  }
  final error = found - end;
  // Chyba väčšia než celý odhad nie je stočený smer, ale niečo iné, napríklad jazda.
  if (error.magnitude < _minErrorM || error.magnitude > walked.last) return;

  final reach = end.x * end.x + end.y * end.y;
  final turnX = (found.x * end.x + found.y * end.y) / reach;
  final turnY = (found.y * end.x - found.x * end.y) / reach;
  final stretch = sqrt(turnX * turnX + turnY * turnY);
  // Pri okruhu, ktorý sa vrátil k svojmu začiatku, sa smer určiť nedá. Chyba sa vtedy rozloží po ceste.
  final turn = sqrt(reach) >= walked.last / 2 && stretch >= 0.5 && stretch <= 2;
  final whole = walked.last + ahead.magnitude;
  for (var i = a; i <= b; i++) {
    final p = guess[i - a];
    move(i, turn ? Point(p.x * turnX - p.y * turnY, p.x * turnY + p.y * turnX) : p + error * (walked[i - a] / whole));
  }
}

const _perDegree = 6371000 * pi / 180;
