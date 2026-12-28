import 'dart:math';

import 'track.dart';

/// Ako rýchlo sa išlo. Pešo je to pomaly, chôdza a beh.
enum Band { slow, medium, fast }

typedef Stop = ({int fromMs, int toMs, TrackPoint at});

/// Tempo trasy: rýchlosť, zastávky a úseky podľa [Band].
class Pace {
  Pace(this._track) {
    if (_path.length > 1) {
      _findStands();
      _findRuns();
    }
    _findTime();
  }

  /// Zastávka pešo je aspoň 8 s bez kroku, inak aspoň 10 s na mieste.
  static const _stepGapMs = 8000;
  static const _standMs = 10000;
  static const _standMps = 0.5;

  /// Od tejto frekvencie krokov za minútu ide o beh, aj keď GPS rýchlosť podhodnotí.
  static const _runCadence = 140;

  final Track _track;
  List<TrackPoint> get _path => _track.path;

  /// Všetko státie medzi prvým a posledným bodom.
  final List<Stop> _stands = [];

  /// Státie, pred ktorým aj po ktorom sa išlo. Čakanie na začiatku a po príchode zastávka nie je.
  final List<Stop> stops = [];

  /// Tempo medzi každým bodom trasy a nasledujúcim.
  final List<Band> bands = [];

  /// Súvislé úseky rovnakého tempa, susedné zdieľajú krajný bod.
  final List<({Band band, List<TrackPoint> points})> runs = [];

  /// Čas v pohybe podľa tempa v celých sekundách, súčet je presne [moving].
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

  /// Státie medzi [fromMs] a [toMs].
  int stoppedMs(int fromMs, int toMs) =>
      _stands.fold(0, (sum, s) => sum + max(0, min(toMs, s.toMs) - max(fromMs, s.fromMs)));

  /// Čas skutočného pohybu.
  late final Duration moving = time.values.fold(Duration.zero, (sum, d) => sum + d);

  /// Čas, o ktorom sa bez krokov a polohy nevie, či sa išlo. Pešo s krokomerom je nulový.
  Duration get unmeasured {
    if (_bySteps || _track.byHand != null) return Duration.zero;
    final known = _onRoute ? _path.last.timeMs - _path.first.timeMs : 0;
    return Duration(seconds: (_track.duration.inMilliseconds - known) ~/ 1000);
  }

  /// Zvyšok záznamu, takže [moving], [standing] a [unmeasured] dajú spolu celý čas.
  Duration get standing =>
      Duration(seconds: max(0, _track.duration.inSeconds - moving.inSeconds - unmeasured.inSeconds));

  /// Priemer bez státia, `null` bez trasy. Pohyb bez polohy sa neráta, lebo nemá metre.
  double? get movingMps {
    if (_track.byHand?.meters case final m?) return m * 1000 / max(1, _track.duration.inMilliseconds);
    if (_path.length < 2) return null;
    final (a, b) = (_path.first.timeMs, _path.last.timeMs);
    final ms = b - a - stoppedMs(a, b);
    return ms <= 0 ? null : _track.distanceM * 1000 / ms;
  }

  bool get _onRoute => _track.hasRoute && _path.length > 1;

  double _raw(int i) {
    if (_path[i].speedMps case final v?) return v;
    final a = _path[max(0, i - 1)], b = _path[min(_path.length - 1, i + 1)];
    return distanceBetween(a, b) * 1000 / max(1, b.timeMs - a.timeMs);
  }

  bool get _bySteps => _track.sport == Sport.walk && _track.stepTimes.isNotEmpty;

  void _findStands() {
    if (!_bySteps) {
      int? from;
      for (var i = 0; i <= _path.length; i++) {
        if (i < _path.length && _raw(i) < _standMps) {
          from ??= i;
        } else if (from != null) {
          final (a, b) = (_path[from], _path[i - 1]);
          if (b.timeMs - a.timeMs >= _standMs) {
            _stand((fromMs: a.timeMs, toMs: b.timeMs, at: a), stop: from > 0 && i < _path.length);
          }
          from = null;
        }
      }
      return;
    }
    final steps = _track.stepTimes;
    final (first, last) = (_path.first.timeMs, _path.last.timeMs);
    final marks = [first, ...steps.where((s) => s > first && s < last), last];
    var p = 0;
    for (var i = 1; i < marks.length; i++) {
      final (from, to) = (marks[i - 1], marks[i]);
      if (to - from < _stepGapMs) continue;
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
      _stand((fromMs: from, toMs: to, at: _path[(p + end) ~/ 2]), stop: i > 1 && steps.last >= to);
    }
  }

  void _stand(Stop s, {required bool stop}) {
    _stands.add(s);
    if (stop) stops.add(s);
  }

  void _findRuns() {
    for (var i = 1; i < _path.length; i++) {
      final (a, b) = (_path[i - 1], _path[i]);
      final band = _band((speeds[i - 1] + speeds[i]) / 2, (a.timeMs + b.timeMs) ~/ 2);
      bands.add(band);
      if (runs.isEmpty || runs.last.band != band) runs.add((band: band, points: [a]));
      runs.last.points.add(b);
    }
  }

  void _findTime() {
    if (_track.byHand != null) {
      time[Band.medium] = Duration(seconds: _track.duration.inSeconds);
      return;
    }
    final ms = {for (final b in Band.values) b: 0};
    void add(Band band, int n) => ms[band] = ms[band]! + n;
    if (_onRoute) {
      for (var i = 1; i < _path.length; i++) {
        final (a, b) = (_path[i - 1].timeMs, _path[i].timeMs);
        add(bands[i - 1], b - a - stoppedMs(a, b));
      }
    }
    if (_bySteps) {
      // Pred prvou polohou z GPS a po poslednej určia pohyb kroky, beh spozná ich frekvencia.
      final steps = _track.stepTimes;
      final (first, last) = _onRoute ? (_path.first.timeMs, _path.last.timeMs) : (_track.endMs, _track.endMs);
      for (var i = 1; i < steps.length; i++) {
        final (a, b) = (steps[i - 1], steps[i]);
        if (b - a >= _stepGapMs) continue;
        final int outside = max(0, min(b, first) - a) + max(0, b - max(a, last));
        if (outside > 0) add(_cadence((a + b) ~/ 2) >= _runCadence ? Band.fast : Band.medium, outside);
      }
    }
    for (final MapEntry(:key, :value) in ms.entries) {
      time[key] = Duration(seconds: (value / 1000).round());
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
