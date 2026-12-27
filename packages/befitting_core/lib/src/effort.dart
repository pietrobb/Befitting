import 'energy.dart';
import 'track.dart';

/// Odporúčanie WHO pre dospelých: 150 minút stredne náročného pohybu týždenne, náročný sa ráta dvakrát.
const weeklyEffortGoal = 150;

/// 1 MET, pokojový výdaj 1 kcal na kilogram za hodinu, v J na kilogram za minútu.
const _met = 4184 / 60;

/// Body za minútu podľa energie navyše oproti pokoju: od 3 MET jeden, od 6 MET dva.
///
/// Energia je na kilogram, takže váhu netreba poznať.
int effortRate(double joulesPerKgMinute) => switch (1 + joulesPerKgMinute / _met) {
  < 3 => 0,
  < 6 => 1,
  _ => 2,
};

/// Náhrada bez GPS: od 100 krokov za minútu je pohyb stredne náročný, od 130 náročný.
int cadenceRate(double stepsPerMinute) => switch (stepsPerMinute) {
  < 100 => 0,
  < 130 => 1,
  _ => 2,
};

/// Body za námahu celej trasy. Bicykel a iný pohyb energiu nemajú, dostanú bod za minútu v pohybe.
double effortOf(Track t) {
  if (t.sport != Sport.walk) return t.pace.moving.inMilliseconds / 60000;
  if (!t.hasRoute || t.path.length < 2) return _byCadence(t, t.startMs, t.endMs);
  var points = 0.0;
  var joules = 0.0;
  var ms = 0;
  void close() {
    if (ms > 0) points += effortRate(joules * 60000 / ms) * ms / 60000;
    joules = 0;
    ms = 0;
  }

  // Po minútach, kratší úsek by rozhodol šum výšky.
  for (final s in t.timedSegments) {
    joules += segmentCost(s.segment);
    ms += s.toMs - s.fromMs - t.pace.stoppedMs(s.fromMs, s.toMs);
    if (ms >= 60000) close();
  }
  close();
  return points + _byCadence(t, t.startMs, t.path.first.timeMs) + _byCadence(t, t.path.last.timeMs, t.endMs);
}

double _byCadence(Track t, int fromMs, int toMs) {
  var points = 0.0;
  for (var a = fromMs; a < toMs; a += 60000) {
    final b = a + 60000 < toMs ? a + 60000 : toMs;
    final minutes = (b - a) / 60000;
    points += cadenceRate(t.stepsBetween(a, b) / minutes) * minutes;
  }
  return points;
}

/// Kalendárne obdobie, týždeň sa začína v pondelok.
enum Period {
  week,
  month,
  year;

  DateTime startOf(DateTime day) => switch (this) {
    week => day.subtract(Duration(days: day.weekday - 1)),
    month => DateTime.utc(day.year, day.month),
    year => DateTime.utc(day.year),
  };
}

/// Súčet od začiatku obdobia. Trasa, o ktorej používateľ ešte nerozhodol, sa neráta.
({double effort, double footM, double otherM}) totalsOf(Iterable<Track> tracks, Period period, DateTime today) {
  final from = period.startOf(today);
  var (effort, footM, otherM) = (0.0, 0.0, 0.0);
  for (final t in tracks) {
    if (t.kind == TrackKind.ask || t.day.isBefore(from) || t.day.isAfter(today)) continue;
    effort += t.effort;
    if (!t.outside) continue;
    t.sport == Sport.walk ? footM += t.distanceM : otherM += t.distanceM;
  }
  return (effort: effort, footM: footM, otherM: otherM);
}
