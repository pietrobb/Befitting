import 'dart:math';

import 'ascent.dart';
import 'day.dart';
import 'dead_reckoning.dart';
import 'driven.dart';
import 'effort.dart';
import 'energy.dart';
import 'heart.dart';
import 'known_route.dart';
import 'pace.dart';
import 'terrain.dart';

/// [ask]: záznam z tlačidla „Idem von“ neopustil okolie začiatku, rozhodne používateľ.
/// [unplaced]: chýbala poloha z GPS, takže sa nevie, či sa chodilo doma alebo vonku.
enum TrackKind { walk, indoor, ask, unplaced }

/// Čím sa išlo. Okrem chôdze a behu to používateľ volí ručne.
enum Sport { walk, bike, scooter, skates, other }

class TrackPoint {
  const TrackPoint(this.timeMs, this.lat, this.lon, this.accuracyM, [this.speedMps]);

  final int timeMs;
  final double lat;
  final double lon;
  final double accuracyM;

  /// Rýchlosť, ktorú zmeralo GPS, `null` keď ju nedalo.
  final double? speedMps;
}

double distanceBetween(TrackPoint a, TrackPoint b) {
  double rad(double d) => d * pi / 180;
  final h =
      pow(sin(rad(b.lat - a.lat) / 2), 2) + cos(rad(a.lat)) * cos(rad(b.lat)) * pow(sin(rad(b.lon - a.lon) / 2), 2);
  return 2 * 6371000 * asin(sqrt(min(1, h)));
}

typedef _Raw = ({
  List<TrackPoint> points,
  List<PressureSample> pressures,
  List<HeightSample> terrain,
  List<int> stepTimes,
  List<HeartSample> heart,
  Track? whole,
});

/// Výsledky, ktoré stačia zoznamom, súčtom a porovnaniu trás.
typedef _Results = ({
  int steps,
  bool outside,
  double distanceM,
  double effort,
  Duration moving,
  Duration riding,
  Climb? climbing,
  bool fromTerrain,
  RideCost joules,
  String? shape,
  HeartSummary? heart,
});

/// Trasa prečítaná zo súboru `.track`. Formát opisuje TrackStore.kt.
class Track {
  Track._({
    required this.id,
    required this.startMs,
    required this.endMs,
    required this.manual,
    required this.sport,
    required this.utcOffset,
    required this.kind,
    required this.endReason,
    required _Raw Function() raw,
    this.group,
    this.byHand,
    this.described,
    _Results? results,
  }) : _load = raw,
       _results = results;

  /// Nečitateľné riadky preskočí: pád telefónu môže posledný useknúť.
  factory Track.parse(String id, String text) {
    int? start;
    int? end;
    TrackKind? kind;
    String? reason;
    var manual = false;
    var sport = Sport.walk;
    var offset = Duration.zero;
    var last = 0;
    final points = <TrackPoint>[];
    final pressures = <PressureSample>[];
    final terrain = <HeightSample>[];
    final steps = <int>[];
    final heart = <HeartSample>[];
    (int, int)? kept;
    ({int from, int to, String group})? part;
    ({double? meters, double? ascentM})? byHand;
    ({String name, double met})? described;
    for (final line in text.split('\n')) {
      final p = line.split(';');
      try {
        switch (p) {
          case ['S', final t, final m, final o]:
            start = last = int.parse(t);
            manual = m == '1';
            offset = Duration(minutes: int.parse(o));
          case ['A', final s]:
            sport = Sport.values.byName(s.toLowerCase());
          case ['P', final t, final lat, final lon, final acc, _, final speed]:
            points.add(
              TrackPoint(
                last = int.parse(t),
                double.parse(lat),
                double.parse(lon),
                double.parse(acc),
                double.tryParse(speed),
              ),
            );
          case ['B', final t, final hPa]:
            pressures.add(PressureSample(last = int.parse(t), double.parse(hPa)));
          case ['Z', final t, final m]:
            terrain.add((timeMs: int.parse(t), m: double.parse(m)));
          case ['K', final t, final n]:
            steps.addAll(List.filled(int.parse(n), last = int.parse(t)));
          case ['R', final t, final n]:
            heart.add((timeMs: int.parse(t), bpm: int.parse(n)));
          case ['E', final t, final k, final r]:
            kind = TrackKind.values.byName(k.toLowerCase());
            end = int.parse(t);
            reason = r;
          case ['T', final from, final to]:
            kept = (int.parse(from), int.parse(to));
          case ['D', final from, final to, final g]:
            part = (from: int.parse(from), to: int.parse(to), group: g);
          case ['H', final m, final up]:
            byHand = (meters: double.tryParse(m), ascentM: double.tryParse(up));
          case ['O', final met, final name]:
            described = (name: name, met: double.parse(met));
        }
      } on FormatException {
        continue;
      } on ArgumentError {
        continue; // neznámy druh trasy alebo pohybu
      }
    }
    if (start == null) throw FormatException('Trasa $id nemá začiatok');
    final until = end ?? last;
    final raw = (
      points: straightenGuesses([...points.where((p) => p.timeMs <= until)]),
      pressures: [...pressures.where((p) => p.timeMs <= until)],
      terrain: terrain,
      stepTimes: [...steps.where((s) => s <= until)]..sort(),
      heart: [...heart.where((h) => h.timeMs <= until)],
      whole: null,
    );
    var all = Track._(
      id: id,
      startMs: start,
      endMs: until,
      manual: manual,
      sport: sport,
      utcOffset: offset,
      kind: kind,
      endReason: reason,
      raw: () => raw,
      byHand: byHand,
      described: described,
    );
    if (part != null && end != null) all = all._slice(part.from, part.to, null, part.group);
    return kept == null || end == null ? all : all.cut(kept.$1, kept.$2);
  }

  /// Ukončená trasa z výsledkov [toJson]. Body, tlak a kroky dodá [load], až keď ich niekto potrebuje.
  factory Track.saved(String id, Map<String, Object?> json, Track Function() load) {
    double? number(String key) => (json[key] as num?)?.toDouble();
    return Track._(
      id: id,
      startMs: json['start'] as int,
      endMs: json['end'] as int,
      manual: json['manual'] as bool,
      sport: Sport.values.byName(json['sport'] as String),
      utcOffset: Duration(minutes: json['offset'] as int),
      kind: TrackKind.values.byName(json['kind'] as String),
      endReason: json['reason'] as String?,
      group: json['group'] as String?,
      byHand: json['byHand'] == true ? (meters: number('handM'), ascentM: number('handUp')) : null,
      described: switch (number('met')) {
        final met? => (name: json['name'] as String, met: met),
        _ => null,
      },
      raw: () => load()._raw,
      results: (
        steps: json['steps'] as int,
        outside: json['outside'] as bool,
        distanceM: number('distance')!,
        effort: number('effort')!,
        moving: Duration(milliseconds: json['moving'] as int),
        riding: Duration(milliseconds: json['riding'] as int? ?? 0),
        climbing: switch ((number('up'), number('down'))) {
          (final up?, final down?) => Climb(ascentM: up, descentM: down),
          _ => null,
        },
        fromTerrain: json['terrain'] == true,
        joules: (perKg: number('joules')!, fixed: number('fixed')!),
        shape: json['shape'] as String?,
        heart: switch (number('bpm')) {
          final mean? => HeartSummary(
            mean: mean,
            top: json['bpmTop'] as int,
            measured: Duration(milliseconds: json['bpmMs'] as int),
          ),
          _ => null,
        },
      ),
    );
  }

  /// Údaje a výsledky ukončenej trasy bez jednotlivých bodov.
  Map<String, Object?> toJson() => {
    'start': startMs,
    'end': endMs,
    'manual': manual,
    'sport': sport.name,
    'offset': utcOffset.inMinutes,
    'kind': kind!.name,
    'reason': ?endReason,
    'group': ?group,
    if (byHand case final h?) ...{'byHand': true, 'handM': ?h.meters, 'handUp': ?h.ascentM},
    if (described case final d?) ...{'name': d.name, 'met': d.met},
    'steps': steps,
    'outside': outside,
    'distance': distanceM,
    'effort': effort,
    'moving': moving.inMilliseconds,
    if (riding > Duration.zero) 'riding': riding.inMilliseconds,
    if (climbing case final c?) ...{'up': c.ascentM, 'down': c.descentM},
    if (fromTerrain) 'terrain': true,
    'joules': joulesPerKg,
    'fixed': _joules.fixed,
    'shape': ?RouteShape.of(this)?.encode(),
    if (heart case final h?) ...{'bpm': h.mean, 'bpmTop': h.top, 'bpmMs': h.measured.inMilliseconds},
  };

  final _Raw Function() _load;
  late final _Raw _raw = _load();
  final _Results? _results;

  /// Tvar uložený pri výpočte výsledkov.
  String? get savedShape => _results?.shape;
  bool get hasResults => _results != null;

  /// Len časť od [fromMs] po [toMs]. Celý záznam zostáva v [whole], takže sa orezanie dá vrátiť (P9).
  Track cut(int fromMs, int toMs) {
    final from = max(fromMs, startMs);
    final to = min(toMs, endMs);
    if (from == startMs && to == endMs || from >= to) return this;
    return _slice(from, to, whole ?? this, group);
  }

  Track _slice(int from, int to, Track? whole, String? group) {
    bool inside(int t) => t >= from && t <= to;
    final raw = (
      points: [...points.where((p) => inside(p.timeMs))],
      pressures: [...pressures.where((p) => inside(p.timeMs))],
      terrain: [..._raw.terrain.where((h) => inside(h.timeMs))],
      stepTimes: [...stepTimes.where(inside)],
      heart: [..._raw.heart.where((h) => inside(h.timeMs))],
      whole: whole,
    );
    return Track._(
      id: id,
      startMs: from,
      endMs: to,
      manual: manual,
      sport: sport,
      utcOffset: utcOffset,
      kind: kind,
      endReason: endReason,
      raw: () => raw,
      group: group,
      byHand: byHand,
      described: described,
    );
  }

  /// Pôvodný záznam orezanej trasy, `null` = trasa je celá.
  Track? get whole => _raw.whole;

  /// Spoločná značka častí, na ktoré používateľ rozdelil jeden záznam. `null` = trasa sa nedelila.
  final String? group;

  /// Údaje pohybu, ktorý používateľ zapísal ručne. `null` = trasa je zmeraná.
  final ({double? meters, double? ascentM})? byHand;

  /// Ručne zapísaná činnosť, ktorej náročnosť v MET odhadla AI z opisu.
  final ({String name, double met})? described;

  static const maxAccuracyM = 30.0;

  final String id;
  final int startMs;
  final int endMs;
  final bool manual;
  final Sport sport;
  final Duration utcOffset;

  /// `null`, kým záznam beží.
  final TrackKind? kind;

  /// Bez trasy ostáva len čas a kroky.
  bool get hasRoute =>
      kind != TrackKind.indoor && kind != TrackKind.unplaced && (byHand == null || byHand!.meters != null);

  /// Kilometre sa rátajú do súčtov, aj keď ich niekto len zapísal a na mape nie sú.
  bool get hasDistance => outside || byHand?.meters != null;

  /// Energia sa dá vypočítať z dĺžky alebo z náročnosti opísanej činnosti.
  bool get hasEnergy => hasDistance || described != null;
  final String? endReason;

  /// Body z GPS, odhadnuté úseky opravené podľa [straightenGuesses].
  List<TrackPoint> get points => _raw.points;
  List<PressureSample> get pressures => _raw.pressures;

  /// Čas každého kroku.
  List<int> get stepTimes => _raw.stepTimes;

  /// Kroky bez tých, ktoré vyrobili otrasy pri jazde.
  late final int steps =
      _results?.steps ?? stepTimes.length - driven.fold(0, (n, d) => n + stepsBetween(d.fromMs, d.toMs));

  /// Kroky od [fromMs] vrátane po [toMs] bez neho.
  int stepsBetween(int fromMs, int toMs) => _stepsBefore(toMs) - _stepsBefore(fromMs);

  int _stepsBefore(int timeMs) {
    var lo = 0;
    var hi = stepTimes.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      stepTimes[mid] < timeMs ? lo = mid + 1 : hi = mid;
    }
    return lo;
  }

  Duration get duration => Duration(milliseconds: endMs - startMs);

  /// Miestny čas začiatku v pásme, kde trasa vznikla.
  DateTime get localStart => DateTime.fromMillisecondsSinceEpoch(startMs, isUtc: true).add(utcOffset);

  /// Deň, do ktorého trasa patrí.
  DateTime get day => dayOf(DateTime.fromMillisecondsSinceEpoch(startMs, isUtc: true), utcOffset);

  /// Trasa vonku. Bežiaci záznam až vtedy, keď opustil okolie začiatku (P12).
  bool get outside =>
      _results?.outside ??
      path.length > 1 &&
          (kind == TrackKind.walk || kind == null && path.any((p) => distanceBetween(path.first, p) >= 50));

  /// Dosť presné body bez skokov: pešo sa nikto nepohybuje rýchlejšie než 10 m/s, na kolesách 25 m/s.
  late final List<TrackPoint> path = () {
    final maxMps = sport == Sport.walk ? 10 : 25;
    final out = <TrackPoint>[];
    for (final p in points.where((p) => p.accuracyM <= maxAccuracyM)) {
      if (out.isNotEmpty) {
        final seconds = (p.timeMs - out.last.timeMs) / 1000;
        if (distanceBetween(out.last, p) > maxMps * seconds) continue;
      }
      out.add(p);
    }
    return out;
  }();

  /// Úseky, na ktorých sa používateľ viezol. Do kilometrov, času, krokov, stúpania ani energie sa nerátajú.
  late final List<Driven> driven = drivenOf(this);

  Duration get riding => _results?.riding ?? pace.time[Band.driven]!;

  /// Viac než vozenia v zázname nie je, zopár krokov okolo vozidla prechádzka nie je.
  bool get mostlyRide => riding > moving * 2;

  /// Posun sa pripočíta až po 10 m, aby chvenie GPS na mieste nevyrábalo metre.
  ///
  /// Metre sú vodorovné, ako na mape. `running` je časť, ktorá sa bežala.
  late final List<({TrackPoint from, TrackPoint to, double meters, double running})> _legs = () {
    final out = <({TrackPoint from, TrackPoint to, double meters, double running})>[];
    if (path.isEmpty) return out;
    var anchor = path.first;
    var all = 0.0;
    var run = 0.0;
    for (var i = 1; i < path.length; i++) {
      final p = path[i];
      if (pace.bands[i - 1] == Band.driven) {
        if (anchor != path[i - 1]) {
          out.add((
            from: anchor,
            to: path[i - 1],
            meters: distanceBetween(anchor, path[i - 1]),
            running: all == 0 ? 0 : run / all,
          ));
        }
        anchor = p;
        all = run = 0;
        continue;
      }
      final step = distanceBetween(path[i - 1], p);
      all += step;
      if (pace.bands[i - 1] == Band.fast) run += step;
      final d = distanceBetween(anchor, p);
      if (d < 10 && p != path.last) continue;
      out.add((from: anchor, to: p, meters: d, running: all == 0 ? 0 : run / all));
      anchor = p;
      all = run = 0;
    }
    return out;
  }();

  /// Prejdená dĺžka po svahu, nie vodorovná dĺžka z mapy. Bez výšok sú rovnaké.
  late final double distanceM =
      _results?.distanceM ?? (byHand != null ? byHand!.meters ?? 0 : segments.fold(0.0, (sum, s) => sum + s.meters));

  late final Pace pace = Pace(this);

  /// Čas skutočného pohybu.
  Duration get moving => _results?.moving ?? pace.moving;

  /// Tep zo snímača, `null` = nemeral sa.
  late final HeartSummary? heart = hasResults ? _results!.heart : HeartSummary.of(_raw.heart);

  /// Body za námahu.
  late final double effort = _results?.effort ?? effortOf(this);

  bool get closedLoop => path.length > 1 && distanceBetween(path.first, path.last) <= 30;

  late final List<double>? _barometer = relief(pressures, closedLoop: closedLoop);

  /// Výšky sú z modelu terénu, lebo barometer chýbal. Sú menej presné.
  late final bool fromTerrain = _results?.fromTerrain ?? (_barometer == null && _raw.terrain.length > 1);

  /// Výška nad začiatkom v časoch [heightTimes], `null` bez barometra aj výšok terénu.
  late final List<double>? heights =
      _barometer ?? (fromTerrain ? [for (final h in _raw.terrain) h.m - _raw.terrain.first.m] : null);
  late final List<int> heightTimes = fromTerrain
      ? [for (final h in _raw.terrain) h.timeMs]
      : [for (final p in pressures) p.timeMs];

  /// `null`, keď výšky nie sú známe.
  late final Climb? climbing = _results != null
      ? _results.climbing
      : switch (byHand?.ascentM) {
          final up? => Climb(ascentM: up, descentM: up),
          _ => heights == null ? null : _climbOnFoot(),
        };

  Climb _climbOnFoot() {
    final step = fromTerrain ? terrainStepM : barometerStepM;
    if (driven.isEmpty) return climb(heights!, step: step);
    var (up, down) = (0.0, 0.0);
    var from = startMs;
    for (final d in [...driven, (fromMs: endMs + 1, toMs: endMs + 1)]) {
      final part = [
        for (final (i, t) in heightTimes.indexed)
          if (t >= from && t < d.fromMs) heights![i],
      ];
      if (part.isNotEmpty) {
        final c = climb(part, step: step);
        up += c.ascentM;
        down += c.descentM;
      }
      from = d.toMs;
    }
    return Climb(ascentM: up, descentM: down);
  }

  /// Úseky na výpočet energie chôdze, dlhé aspoň 25 m. Bez výšok majú sklon nula.
  late final List<Segment> segments = byHand == null ? [for (final s in timedSegments) s.segment] : _guessed;

  /// Zapísaný pohyb: polovica cesty hore, polovica dolu. Od 7,5 km/h je to beh.
  List<Segment> get _guessed {
    final meters = byHand!.meters;
    if (meters == null || meters <= 0) return const [];
    final running = meters * 3600 / max(1, endMs - startMs) >= 7.5 ? 1.0 : 0.0;
    final slope = (byHand!.ascentM ?? 0) / (meters / 2);
    return [
      (meters: meters / 2, slope: slope, running: running),
      (meters: meters / 2, slope: -slope, running: running),
    ];
  }

  late final List<({Segment segment, int fromMs, int toMs})> timedSegments = () {
    final out = <({Segment segment, int fromMs, int toMs})>[];
    if (_legs.isEmpty) return out;
    var fromMs = _legs.first.from.timeMs;
    var from = heightAt(fromMs) ?? 0;
    var meters = 0.0;
    var run = 0.0;
    for (final (i, leg) in _legs.indexed) {
      if (meters == 0) {
        fromMs = leg.from.timeMs;
        from = heightAt(fromMs) ?? 0;
      }
      meters += leg.meters;
      run += leg.meters * leg.running;
      // Pred jazdou sa úsek uzavrie, aby do neho nepatril jej čas ani prevýšenie.
      final last = i == _legs.length - 1 || _legs[i + 1].from != leg.to;
      if (meters == 0 || meters < 25 && !last) continue;
      final to = heightAt(leg.to.timeMs) ?? 0;
      final rise = to - from;
      out.add((
        segment: (meters: sqrt(meters * meters + rise * rise), slope: rise / meters, running: run / meters),
        fromMs: fromMs,
        toMs: leg.to.timeMs,
      ));
      meters = run = 0;
    }
    return out;
  }();

  /// Úseky jazdy na kolesách dlhé aspoň 100 m, na kratších by rýchlosť a sklon určoval šum GPS a barometra.
  List<Ride> get _rides {
    if (byHand != null) {
      return [
        for (final s in segments) (meters: s.meters, slope: s.slope, seconds: moving.inSeconds / segments.length),
      ];
    }
    final out = <Ride>[];
    var (flat, rise, ms) = (0.0, 0.0, 0);
    for (final s in timedSegments) {
      final m = s.segment.meters / sqrt(1 + s.segment.slope * s.segment.slope);
      flat += m;
      rise += m * s.segment.slope;
      ms += s.toMs - s.fromMs - pace.stoppedMs(s.fromMs, s.toMs);
      if (flat < 100 && s != timedSegments.last) continue;
      out.add((meters: sqrt(flat * flat + rise * rise), slope: rise / flat, seconds: ms / 1000));
      (flat, rise, ms) = (0.0, 0.0, 0);
    }
    return out;
  }

  /// Energia pohybu navyše oproti pokoju.
  double energyKcal(double weightKg) => (weightKg * _joules.perKg + _joules.fixed) / 4184;

  late final RideCost _joules =
      _results?.joules ??
      (described != null
          ? (perKg: metCost(described!.met, duration), fixed: 0)
          : sport == Sport.walk
          ? (perKg: jouleCost(segments), fixed: 0)
          : rideCost(sport, _rides));

  /// Časť energie, ktorá pripadá na kilogram váhy, v J. Pešo je to celá.
  double get joulesPerKg => _joules.perKg;

  /// Tlak vo chvíli [timeMs], `null` bez barometra.
  double? pressureAt(int timeMs) =>
      pressures.isEmpty ? null : pressures[_firstFrom(timeMs, pressures.length, (i) => pressures[i].timeMs)].hPa;

  /// Výška nad začiatkom vo chvíli [timeMs], `null`, keď výšky nie sú známe.
  double? heightAt(int timeMs) => heights?[_firstFrom(timeMs, heightTimes.length, (i) => heightTimes[i])];

  /// Prvá z [n] vzoriek od [timeMs], inak posledná.
  static int _firstFrom(int timeMs, int n, int Function(int i) at) {
    var lo = 0;
    var hi = n - 1;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      at(mid) < timeMs ? lo = mid + 1 : hi = mid;
    }
    return lo;
  }
}
