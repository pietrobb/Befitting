import 'track.dart';

/// Trasy vonku vo formáte GPX 1.1, od najstaršej. Výšky chýbajú: appka pozná len výšku nad začiatkom trasy.
///
/// Body bližšie než [hideM] od začiatku a konca trasy sa vynechajú, aby súbor neprezradil bydlisko.
String gpx(Iterable<Track> tracks, {double hideM = 0}) {
  String time(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();
  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<gpx version="1.1" creator="Befitting" xmlns="http://www.topografix.com/GPX/1/1">');
  for (final t in [
    ...tracks.where((t) => t.kind == TrackKind.walk && t.outside),
  ]..sort((a, b) => a.startMs.compareTo(b.startMs))) {
    final segments = <List<TrackPoint>>[[]];
    for (final p in t.path) {
      if (hideM > 0 && (distanceBetween(t.path.first, p) < hideM || distanceBetween(t.path.last, p) < hideM)) {
        if (segments.last.isNotEmpty) segments.add([]);
      } else {
        segments.last.add(p);
      }
    }
    if (segments.first.isEmpty) continue;
    out.writeln('<trk><name>${t.localStart.toIso8601String().substring(0, 16).replaceFirst('T', ' ')}</name>');
    out.writeln('<type>${t.sport.name}</type>');
    for (final s in segments.where((s) => s.isNotEmpty)) {
      out.writeln('<trkseg>');
      for (final p in s) {
        out.writeln('<trkpt lat="${p.lat}" lon="${p.lon}"><time>${time(p.timeMs)}</time></trkpt>');
      }
      out.writeln('</trkseg>');
    }
    out.writeln('</trk>');
  }
  return (out..writeln('</gpx>')).toString();
}
