import 'dart:math';

import 'track.dart';

/// Ako rýchlo sa išlo. Pešo je to pomaly, chôdza a beh.
enum Band { slow, medium, fast }

typedef Stop = ({int fromMs, int toMs, TrackPoint at});

/// Tempo trasy: rýchlosť, zastávky a úseky podľa [Band].
class Pace {
  Pace(this._track) {
    if (_path.length < 2) return;
    _findStops();
    _findRuns();
  }

  /// Zastávka pešo je aspoň 8 s bez kroku, inak aspoň 10 s na mieste.
  static const _stepGapMs = 8000;
  static const _standMs = 10000;
  static const _standMps = 0.5;

  /// Od tejto frekvencie krokov za minútu ide o beh, aj keď GPS rýchlosť podhodnotí.
  static const _runCadence = 140;

  final Track _track;
  List<TrackPoint> get _path => _track.path;

  /// Zastávky medzi prvým a posledným bodom, státie po príchode sa neráta.
  final List<Stop> stops = [];

  /// Tempo medzi každým bodom trasy a nasledujúcim.
  final List<Band> bands = [];

  /// Súvislé úseky rovnakého tempa, susedné zdieľajú krajný bod.
  final List<({Band band, List<TrackPoint> points})> runs = [];

  /// Čas v pohybe podľa tempa.
  final Map<Band, Duration> time = {for (final b in Band.values) b: Duration.zero};

  /// Rýchlosť v m/s pre každý bod trasy, stredná z troch meraní, aby jeden skok GPS nespravil rekord.
  late final List<double> speeds = [
    for (var i = 0; i < _path.length; i++)
      () {
        final near = [for (var j = max(0, i - 1); j <= min(_path.length - 1, i + 1); j++) _raw(j)]..sort();
        return near[(near.length - 1) ~/ 2];
      }(),
  ];

  /// Najvyššia rýchlosť, ktorá vydržala aspoň dve merania. `null` bez trasy.
  double? get topMps => _path.length < 2 ? null : speeds.reduce(max);

  Duration get stopped => Duration(milliseconds: stops.fold(0, (sum, s) => sum + s.toMs - s.fromMs));

  /// Státie medzi [fromMs] a [toMs].
  int stoppedMs(int fromMs, int toMs) =>
      stops.fold(0, (sum, s) => sum + max(0, min(toMs, s.toMs) - max(fromMs, s.fromMs)));

  /// Čas skutočného pohybu. Kým GPS nemá polohu a pri pohybe bez trasy ho určia kroky.
  late final Duration moving = () {
    final t = _track;
    final route = t.hasRoute && _path.length > 1;
    var ms = route ? time.values.fold(0, (sum, d) => sum + d.inMilliseconds) : 0;
    if (t.sport != Sport.walk) return Duration(milliseconds: ms);
    for (var i = 1; i < t.stepTimes.length; i++) {
      final (a, b) = (t.stepTimes[i - 1], t.stepTimes[i]);
      if (b - a < _stepGapMs && (!route || b <= _path.first.timeMs || a >= _path.last.timeMs)) ms += b - a;
    }
    return Duration(milliseconds: ms);
  }();

  /// Priemer bez zastávok, `null` bez trasy.
  double? get movingMps {
    final ms = time.values.fold(0, (sum, d) => sum + d.inMilliseconds);
    return ms == 0 ? null : _track.distanceM * 1000 / ms;
  }

  double _raw(int i) {
    if (_path[i].speedMps case final v?) return v;
    final a = _path[max(0, i - 1)], b = _path[min(_path.length - 1, i + 1)];
    return distanceBetween(a, b) * 1000 / max(1, b.timeMs - a.timeMs);
  }

  bool get _bySteps => _track.sport == Sport.walk && _track.stepTimes.isNotEmpty;

  void _findStops() {
    if (!_bySteps) {
      int? from;
      for (var i = 0; i <= _path.length; i++) {
        if (i < _path.length && _raw(i) < _standMps) {
          from ??= i;
        } else if (from != null) {
          final (a, b) = (_path[from], _path[i - 1]);
          if (b.timeMs - a.timeMs >= _standMs && i < _path.length) stops.add((fromMs: a.timeMs, toMs: b.timeMs, at: a));
          from = null;
        }
      }
      return;
    }
    final steps = _track.stepTimes;
    var p = 0;
    for (var i = 1; i < steps.length; i++) {
      final (from, to) = (steps[i - 1], steps[i]);
      if (to - from < _stepGapMs || from < _path.first.timeMs || to > _path.last.timeMs) continue;
      while (_path[p].timeMs < from) {
        p++;
      }
      // Telefón na kočíku kroky neráta, ale GPS vidí, že sa ide.
      var end = p;
      var stood = false;
      for (; _path[end].timeMs < to; end++) {
        stood |= _raw(end) < _standMps;
      }
      if (end > p && !stood) continue;
      stops.add((fromMs: from, toMs: to, at: _path[(p + end) ~/ 2]));
    }
  }

  void _findRuns() {
    for (var i = 1; i < _path.length; i++) {
      final (a, b) = (_path[i - 1], _path[i]);
      final band = _band((speeds[i - 1] + speeds[i]) / 2, (a.timeMs + b.timeMs) ~/ 2);
      bands.add(band);
      if (runs.isEmpty || runs.last.band != band) runs.add((band: band, points: [a]));
      runs.last.points.add(b);
      final ms = b.timeMs - a.timeMs - stoppedMs(a.timeMs, b.timeMs);
      time[band] = time[band]! + Duration(milliseconds: ms);
    }
  }

  Band _band(double mps, int timeMs) {
    final kmh = mps * 3.6;
    if (_track.sport != Sport.walk) {
      return switch (kmh) {
        < 10 => Band.slow,
        < 20 => Band.medium,
        _ => Band.fast,
      };
    }
    if (kmh < 3.5) return Band.slow;
    return kmh >= 7.5 || _cadence(timeMs) >= _runCadence ? Band.fast : Band.medium;
  }

  /// Kroky za minútu v 15 s okolo [timeMs], na kraji záznamu v kratšom okne.
  double _cadence(int timeMs) {
    final from = max(_track.startMs, timeMs - 7500), to = min(_track.endMs, timeMs + 7500);
    return _track.stepsBetween(from, to) * 60000 / max(1, to - from);
  }
}
