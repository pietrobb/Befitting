import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/foundation.dart';

import 'app_data.dart';
import 'tracking.dart';

/// Obsah zálohy: databáza ako JSON a súbory, ktoré k nej patria. Kľúč AI v nej nie je.
class Backup {
  const Backup(this.data, this.files);

  final Map<String, Object?> data;

  /// Cesta v priečinku appky -> obsah.
  final Map<String, Uint8List> files;

  DateTime get created => DateTime.fromMillisecondsSinceEpoch(data['created'] as int? ?? 0);

  int _count(String table) => (((data['tables'] as Map)[table] as Map?)?['rows'] as List?)?.length ?? 0;
  int get meals => _count('meals');
  int get tracks => _count('activities');
  int get measures => _count('body_measures');
}

class WrongPassword implements Exception {}

/// Iné súbory sa zo zálohy nezapíšu, ani keby v nej boli.
final _known = RegExp(r'^(settings\.json|voice\.json|tracks/[\w-]+\.track|photos/[\w-]+\.jpg)$');

Uint8List _zip((Map<String, Object?>, Map<String, String>, String?) job) {
  final (data, files, password) = job;
  final a = Archive()..addFile(ArchiveFile.string('befitting.json', jsonEncode(data)));
  for (final MapEntry(:key, :value) in files.entries) {
    a.addFile(ArchiveFile.bytes(key, File(value).readAsBytesSync()));
  }
  return ZipEncoder(password: password).encodeBytes(a);
}

Backup _unzip((String, String?) job) {
  final (path, password) = job;
  try {
    final a = ZipDecoder().decodeBytes(File(path).readAsBytesSync(), password: password);
    final json = a.findFile('befitting.json');
    if (json == null) throw const FormatException('Toto nie je záloha appky Befitting.');
    final data = jsonDecode(utf8.decode(json.content)) as Map<String, Object?>;
    if (data['tables'] is! Map) throw const FormatException('Toto nie je záloha appky Befitting.');
    return Backup(data, {
      for (final f in a.files)
        if (f.isFile && _known.hasMatch(f.name)) f.name: f.content,
    });
  } on ArchivePasswordException {
    throw WrongPassword();
  } on ArchiveException {
    throw const FormatException('Súbor sa nedá prečítať. Nie je to záloha alebo je poškodený.');
  }
}

Future<Backup> readBackup(String path, {String? password}) => compute(_unzip, (path, password));

/// Záloha, exporty a mazanie. Volajúci stráži, že sa práve nezaznamenáva trasa.
extension AppBackup on AppData {
  File get _undo => File('${dir.path}/pred-obnovou.zip');
  bool get canUndoRestore => _undo.existsSync();

  List<File> _filesIn(String name) {
    final d = Directory('${dir.path}/$name');
    return d.existsSync() ? [...d.listSync().whereType<File>()] : const [];
  }

  /// Miesto, ktoré appka zaberá svojimi dátami.
  int get storedBytes =>
      [..._filesIn('.'), ..._filesIn('tracks'), ..._filesIn('photos')].fold(0, (sum, f) => sum + f.lengthSync());

  Future<void> writeBackup(File to, {String? password}) async {
    final data = {'app': 'befitting', 'created': DateTime.now().millisecondsSinceEpoch, ...await db.dump()};
    final files = <String, String>{};
    for (final f in [..._filesIn('.'), ..._filesIn('tracks'), ..._filesIn('photos')]) {
      final name = f.path.replaceAll(r'\', '/').split('/');
      final key = switch (name[name.length - 2]) {
        'tracks' || 'photos' => name.skip(name.length - 2).join('/'),
        _ => name.last,
      };
      if (_known.hasMatch(key)) files[key] = f.path;
    }
    await to.writeAsBytes(await compute(_zip, (data, files, password)), flush: true);
  }

  /// Nahradí všetko obsahom zálohy. Doterajší stav sa predtým odloží, vráti ho [undoRestore].
  Future<void> restore(Backup b) async {
    final part = File('${_undo.path}.part');
    await writeBackup(part);
    await part.rename(_undo.path);
    await _replace(b);
  }

  Future<void> undoRestore() async {
    await _replace(await readBackup(_undo.path));
    await _undo.delete();
    changed();
  }

  Future<void> _replace(Backup b) async {
    await db.load(b.data); // Najprv databáza: ak záloha nesedí, súbory zostanú pôvodné.
    _deleteFiles();
    for (final MapEntry(:key, :value) in b.files.entries) {
      final f = File('${dir.path}/$key');
      await f.parent.create(recursive: true);
      await f.writeAsBytes(value, flush: true);
    }
    await _reopen();
  }

  void _deleteFiles() {
    for (final f in [..._filesIn('tracks'), ..._filesIn('photos')]) {
      f.deleteSync();
    }
    for (final name in ['settings.json', 'voice.json']) {
      final f = File('${dir.path}/$name');
      if (f.existsSync()) f.deleteSync();
    }
  }

  Future<void> _reopen() async {
    Tracking.reread();
    await reload();
    await movement.refresh();
  }

  /// Zmaže všetko vrátane kľúčov AI a odloženého stavu pred obnovou.
  Future<void> wipe() async {
    await db.wipe();
    _deleteFiles();
    if (canUndoRestore) _undo.deleteSync();
    for (final p in LlmProvider.values) {
      await keys.write(p, null);
    }
    await Tracking.forgetSteps();
    await _reopen();
  }

  Future<void> writeCsv(File to) async {
    final a = Archive();
    for (final MapEntry(:key, :value) in (await db.csvFiles()).entries) {
      a.addFile(ArchiveFile.string(key, value));
    }
    await to.writeAsBytes(ZipEncoder().encodeBytes(a), flush: true);
  }

  Future<void> writeGpx(File to, {required bool hideHome}) async {
    await movement.refresh();
    await to.writeAsString(gpx(movement.tracks, hideM: hideHome ? 200 : 0), flush: true);
  }
}
