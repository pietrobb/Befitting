import 'dart:math';

import 'expenditure.dart';

typedef HeartSample = ({int timeMs, int bpm});

/// Tep počas trasy. Priemer je vážený časom, [measured] je čas, za ktorý tep naozaj je.
class HeartSummary {
  const HeartSummary({required this.mean, required this.top, required this.measured});

  final double mean;
  final int top;
  final Duration measured;

  /// Dlhšia medzera je výpadok snímača, nie tep.
  static const gapMs = 30000;

  static HeartSummary? of(List<HeartSample> samples) {
    var (sum, ms, top) = (0.0, 0, 0);
    for (final (i, s) in samples.indexed) {
      top = max(top, s.bpm);
      if (i == 0) continue;
      final gap = s.timeMs - samples[i - 1].timeMs;
      if (gap <= 0 || gap > gapMs) continue;
      sum += gap * (s.bpm + samples[i - 1].bpm) / 2;
      ms += gap;
    }
    return ms == 0
        ? null
        : HeartSummary(
            mean: sum / ms,
            top: top,
            measured: Duration(milliseconds: ms),
          );
  }
}

/// Odhad energie navyše oproti pokoju z priemerného tepu počas [duration], podľa Keytela a kol. (2005).
///
/// Vzorec vznikol pri súvislej námahe. Pod 90 tepov za minútu a pri tepe z menej než 80 % času nič netvrdí.
double? heartKcal(
  HeartSummary h, {
  required Duration duration,
  required Sex sex,
  required double weightKg,
  required int age,
  required double restingPerDay,
}) {
  if (h.mean < 90 || h.measured < duration * 0.8 || duration < const Duration(minutes: 5)) return null;
  final kjPerMin = switch (sex) {
    Sex.male => -55.0969 + 0.6309 * h.mean + 0.1988 * weightKg + 0.2017 * age,
    Sex.female => -20.4022 + 0.4472 * h.mean - 0.1263 * weightKg + 0.074 * age,
  };
  final minutes = duration.inMilliseconds / 60000;
  return max(0, (kjPerMin / 4.184 - restingPerDay / 1440) * minutes);
}
