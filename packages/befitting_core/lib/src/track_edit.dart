import 'terrain.dart';
import 'track.dart';

/// Obsah súboru `.track` pre pohyb zapísaný ručne. [start] je miestny čas.
String handTrack({
  required DateTime start,
  required Duration duration,
  required Sport sport,
  double? meters,
  double? ascentM,
  ({String name, double met})? described,
}) {
  final from = start.millisecondsSinceEpoch;
  return [
    'V;1',
    'S;$from;1;${start.timeZoneOffset.inMinutes}',
    if (sport != Sport.walk) 'A;${sport.name.toUpperCase()}',
    'H;${meters ?? ''};${ascentM ?? ''}',
    if (described case final d?) 'O;${d.met};${d.name.replaceAll(RegExp(r'[;\s]+'), ' ').trim()}',
    'E;${from + duration.inMilliseconds};WALK;HAND',
    '',
  ].join('\n');
}

String _with(String text, List<String> added) => [
  for (final l in text.trimRight().split('\n'))
    if (!l.startsWith('T;') && !l.startsWith('D;')) l,
  ...added,
  '',
].join('\n');

/// Obsah súborov dvoch častí, na ktoré sa [t] rozdelí vo chvíli [atMs]. Orezanie zostane.
///
/// Každá časť nesie celý záznam, preto sa dajú spojiť späť, aj keď sa druhá medzitým zmaže.
(String, String) splitTrack(String text, Track t, int atMs) {
  final part = t.whole ?? t;
  final group = t.group ?? t.id;
  String side(int from, int to, int keptFrom, int keptTo) =>
      _with(text, ['D;$from;$to;$group', if (keptFrom != from || keptTo != to) 'T;$keptFrom;$keptTo']);
  return (side(part.startMs, atMs, t.startMs, atMs), side(atMs, part.endMs, atMs, t.endMs));
}

/// Obsah súboru so spojeným záznamom. Orezanie začiatku prvej časti a konca poslednej zostane.
String joinTrack(String text, List<Track> parts) {
  // Výšky terénu môžu byť len z jednej časti, doplnia sa znova pre celok.
  final joined = _with(withoutTerrain(text), const []);
  final all = Track.parse('', joined);
  final first = parts.reduce((a, b) => b.startMs < a.startMs ? b : a);
  final last = parts.reduce((a, b) => b.endMs > a.endMs ? b : a);
  final from = first.startMs > (first.whole ?? first).startMs ? first.startMs : all.startMs;
  final to = last.endMs < (last.whole ?? last).endMs ? last.endMs : all.endMs;
  return from == all.startMs && to == all.endMs ? joined : _with(joined, ['T;$from;$to']);
}
