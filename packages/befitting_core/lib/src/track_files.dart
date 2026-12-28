import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'track.dart';

typedef _Entry = ({int modified, int size, Map<String, Object?>? json, Track track});

/// Trasy v priečinku [dir]. Výsledky ukončených trás sú uložené v [store], takže nezmenený súbor
/// sa po spustení appky nečíta ani neprepočítava.
class TrackFiles {
  TrackFiles(this.dir, this.store);

  /// Zvýšte pri každej zmene výpočtov, ktoré ukladá [Track.toJson].
  static const version = 1;

  /// Od toľkých zmenených súborov sa počíta mimo hlavného vlákna, po dávkach, aby zatvorenie appky nezahodilo všetko.
  static const _many = 6;
  static const _batch = 50;

  final String dir;
  final File store;

  Map<String, _Entry>? _known;

  /// Po zápise trasy: čas zmeny súboru je len na sekundy, druhá zmena v tej istej by sa nespoznala.
  void forget(String id) => _known?.remove(id);

  /// Trasy od najnovšej. Nečitateľný súbor nesmie skryť ostatné.
  Future<List<Track>> load() async {
    final d = Directory(dir);
    if (!d.existsSync()) return [];
    final known = _known ??= await _read();
    final present = <String>{};
    final changed = <(String, FileStat)>[];
    for (final f in d.listSync().whereType<File>().where((f) => f.path.endsWith('.track'))) {
      final id = f.uri.pathSegments.last.replaceAll('.track', '');
      final s = f.statSync();
      present.add(id);
      final old = known[id];
      if (old == null || old.modified != s.modified.millisecondsSinceEpoch || old.size != s.size) changed.add((id, s));
    }
    final before = known.length;
    known.removeWhere((id, _) => !present.contains(id));
    var dirty = known.length != before;
    for (var i = 0; i < changed.length; i += _batch) {
      final batch = changed.skip(i).take(_batch).toList();
      final ready = batch.length < _many
          ? const <String, Map<String, Object?>>{}
          : await _inBackground(dir, [for (final (id, _) in batch) id]);
      for (final (id, s) in batch) {
        dirty |= known.remove(id)?.json != null;
        var json = ready[id];
        final Track track;
        if (json != null) {
          track = _saved(id, json);
        } else {
          try {
            final whole = Track.parse(id, await _file(dir, id).readAsString());
            json = whole.kind == null ? null : whole.toJson();
            track = json == null ? whole : Track.saved(id, json, () => whole);
          } on FormatException {
            continue;
          } on FileSystemException {
            continue; // Medzitým zmazaný.
          }
        }
        known[id] = (modified: s.modified.millisecondsSinceEpoch, size: s.size, json: json, track: track);
        dirty |= json != null;
      }
      if (dirty) await _write(known);
      dirty = false;
    }
    if (dirty) await _write(known);
    return [for (final e in known.values) e.track]..sort((a, b) => b.startMs.compareTo(a.startMs));
  }

  Track _saved(String id, Map<String, Object?> json) => Track.saved(id, json, () {
    try {
      return Track.parse(id, _file(dir, id).readAsStringSync());
    } on FileSystemException {
      return Track.parse(id, 'S;${json['start']};0;0'); // Práve zmazaná, obrazovka ju kreslí naposledy.
    }
  });

  Future<Map<String, _Entry>> _read() async {
    if (!store.existsSync()) return {};
    try {
      final all = jsonDecode(await store.readAsString()) as Map<String, Object?>;
      if (all['version'] != version) return {};
      return {
        for (final MapEntry(key: id, :value) in (all['tracks'] as Map<String, Object?>).entries)
          if (value case {
            'modified': final int modified,
            'size': final int size,
            'track': final Map<String, Object?> json,
          })
            id: (modified: modified, size: size, json: json, track: _saved(id, json)),
      };
    } on FormatException {
      return {};
    }
  }

  Future<void> _write(Map<String, _Entry> known) async {
    final text = jsonEncode({
      'version': version,
      'tracks': {
        for (final MapEntry(key: id, value: e) in known.entries)
          if (e.json != null) id: {'modified': e.modified, 'size': e.size, 'track': e.json},
      },
    });
    try {
      final part = File('${store.path}.tmp');
      await part.writeAsString(text, flush: true);
      await part.rename(store.path);
    } on FileSystemException {
      return; // Bez miesta v telefóne sa trasy nabudúce len vypočítajú znova.
    }
  }
}

File _file(String dir, String id) => File('$dir/$id.track');

Future<Map<String, Map<String, Object?>>> _inBackground(String dir, List<String> ids) =>
    Isolate.run(() => _results(dir, ids));

/// Výsledky ukončených trás. Bežiace a nečitateľné vynechá.
Map<String, Map<String, Object?>> _results(String dir, List<String> ids) {
  final out = <String, Map<String, Object?>>{};
  for (final id in ids) {
    try {
      final t = Track.parse(id, _file(dir, id).readAsStringSync());
      if (t.kind != null) out[id] = t.toJson();
    } on FormatException {
      continue;
    } on FileSystemException {
      continue;
    }
  }
  return out;
}
