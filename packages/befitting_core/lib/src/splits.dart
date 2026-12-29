import 'track.dart';

/// Kilometer trasy, posledný je kratší. [riseM] je rozdiel výšky konca a začiatku, `null`, keď výšky nie sú známe.
typedef KmSplit = ({double meters, Duration moving, double? riseM});

/// Trasa po kilometroch, čas je bez státia. Trasa kratšia než kilometer sa nedelí.
List<KmSplit> splitsOf(Track t) {
  if (t.distanceM < 1000) return const [];
  final out = <KmSplit>[];
  var fromMs = t.timedSegments.first.fromMs;
  var meters = 0.0;
  void close(int toMs) {
    final from = t.heightAt(fromMs), to = t.heightAt(toMs);
    out.add((
      meters: meters,
      moving: Duration(milliseconds: toMs - fromMs - t.pace.stoppedMs(fromMs, toMs)),
      riseM: from == null || to == null ? null : to - from,
    ));
    fromMs = toMs;
    meters = 0;
  }

  for (final s in t.timedSegments) {
    var (left, at) = (s.segment.meters, s.fromMs);
    while (meters + left >= 1000) {
      final part = 1000 - meters;
      at += ((s.toMs - at) * part / left).round();
      left -= part;
      meters = 1000;
      close(at);
    }
    meters += left;
  }
  // Pár metrov za posledným kilometrom by dalo nezmyselné tempo.
  if (meters >= 50) close(t.timedSegments.last.toMs);
  return out;
}
