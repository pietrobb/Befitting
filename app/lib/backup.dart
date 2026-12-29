import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/foundation.dart';

import 'app_data.dart';
import 'tracking.dart';

/// Záloha v súbore [path]. Obsah sa číta až pri obnove, a to po častiach.
///
/// V ZIP je `befitting.json` s hlavičkou, databáza po častiach v `db` a súbory, ktoré k nej patria. Záloha verzie 1
/// mala celú databázu priamo v hlavičke. Kľúč AI v zálohe nie je.
class Backup {
  const Backup(
    this.path,
    this.password, {
    required this.created,
    required this.format,
    required this.schema,
    required this.meals,
    required this.tracks,
    required this.measures,
  });

  final String path;
  final String? password;
  final DateTime created;
  final int format;
  final int schema;
  final int meals;
  final int tracks;
  final int measures;
}

class WrongPassword implements Exception {}

/// Iné súbory sa zo zálohy nezapíšu, ani keby v nej boli.
final _known = RegExp(r'^(settings\.json|voice\.json|tracks/[\w-]+\.(track|\d+\.trash)|photos/[\w-]+\.jpg)$');
final _part = RegExp(r'^db/\d+\.json$');

const _head = 'befitting.json';
String _partName(int n) => 'db/${'$n'.padLeft(5, '0')}.json';

/// Zapíše [files] (názov v ZIP -> cesta) do súboru, v pamäti je vždy len jeden. Skončí, keď sa objaví súbor [stop]:
/// balenie s fotkami trvá aj desiatky sekúnd a otvorená appka naň čakať nemôže.
void _zip(({String to, Map<String, String> files, String? password, String? stop}) job) {
  final (:to, :files, :password, :stop) = job;
  final out = OutputFileStream(to);
  try {
    final zip = ZipEncoder(password: password)..startEncode(out);
    for (final MapEntry(:key, :value) in files.entries) {
      if (stop != null && File(stop).existsSync()) throw FileSystemException('zastavené', to);
      final content = InputFileStream(value);
      final entry = ArchiveFile.stream(key, content);
      // Fotky sú už zbalené, druhé balenie by len brzdilo.
      if (key.endsWith('.jpg')) entry.compression = CompressionType.none;
      try {
        zip.add(entry, autoClose: false);
      } finally {
        content.closeSync();
      }
    }
    zip.endEncode();
  } finally {
    out.closeSync();
  }
}

/// Otvorí ZIP a chyby knižnice preloží na [WrongPassword] a [FormatException].
T _open<T>(String path, String? password, T Function(Archive a, Map<String, Object?> head) read) {
  final input = InputFileStream(path);
  try {
    final a = ZipDecoder().decodeStream(input, password: password, verify: true);
    final json = a.findFile(_head);
    if (json == null) throw FormatException(tr('Toto nie je záloha appky Befitting.'));
    return read(a, jsonDecode(utf8.decode(json.content)) as Map<String, Object?>);
  } on ArchivePasswordException {
    throw WrongPassword();
  } on ArchiveException {
    throw FormatException(tr('Súbor sa nedá prečítať. Nie je to záloha alebo je poškodený.'));
  } on TypeError {
    throw FormatException(tr('Toto nie je záloha appky Befitting.'));
  } finally {
    input.closeSync();
  }
}

Backup _readHead((String, String?) job) {
  final (path, password) = job;
  return _open(path, password, (_, head) {
    final tables = head['tables']! as Map;
    int count(String table) => switch (head['counts']) {
      final Map counts => counts[table] as int,
      _ => ((tables[table] as Map?)?['rows'] as List?)?.length ?? 0,
    };
    return Backup(
      path,
      password,
      created: DateTime.fromMillisecondsSinceEpoch(head['created'] as int? ?? 0),
      format: head['format']! as int,
      schema: head['schema']! as int,
      meals: count('meals'),
      tracks: count('activities'),
      measures: count('body_measures'),
    );
  });
}

/// Rozbalí všetko, čo do zálohy patrí, do priečinka. Každý súbor sa pritom overí.
void _unpack((String, String?, String) job) {
  final (path, password, to) = job;
  _open(path, password, (a, head) {
    Directory('$to/db').createSync(recursive: true);
    var n = 0;
    for (final part in partsOf(head)) {
      File('$to/${_partName(n++)}').writeAsStringSync(jsonEncode(part));
    }
    for (final f in a.files) {
      if (!f.isFile || !_known.hasMatch(f.name) && !_part.hasMatch(f.name)) continue;
      final file = File('$to/${f.name}');
      file.parent.createSync(recursive: true);
      final out = OutputFileStream(file.path);
      try {
        f.writeContent(out);
      } finally {
        out.closeSync();
      }
    }
  });
}

Future<Backup> readBackup(String path, {String? password}) => compute(_readHead, (path, password));

/// Rozbalená záloha v dočasnom priečinku.
class _Unpacked {
  const _Unpacked(this.dir);

  final Directory dir;

  Iterable<File> _files(String name) sync* {
    final d = Directory('${dir.path}/$name');
    if (d.existsSync()) yield* d.listSync().whereType<File>();
  }

  /// Časti databázy v poradí, každá sa prečíta, až keď na ňu príde rad.
  Iterable<BackupPart> get parts => (_files(
    'db',
  ).map((f) => f.path).toList()..sort()).map((path) => jsonDecode(File(path).readAsStringSync()) as BackupPart);

  /// Presunie súbory do priečinka appky, [keep] = čo tam už je, zostane.
  void moveTo(Directory app, {required bool keep}) {
    for (final name in ['.', 'tracks', 'photos']) {
      for (final f in _files(name)) {
        final to = File('${app.path}/$name/${f.uri.pathSegments.last}');
        if (keep && to.existsSync()) continue;
        to.parent.createSync(recursive: true);
        f.renameSync(to.path);
      }
    }
  }
}

/// Rozbalí zálohu [b] vedľa dát appky v [dir] a dá ju [use]. Kým sa nerozbalí a neoverí celá, nič sa nezmení.
Future<void> _unpacked(Directory dir, Backup b, Future<void> Function(_Unpacked u) use) =>
    _inFolder(dir, 'obnova', (folder) async {
      await compute(_unpack, (b.path, b.password, folder.path));
      await use(_Unpacked(folder));
    });

/// Dočasný priečinok, ktorý po práci zmizne. Po páde v ňom môžu byť zvyšky, preto začína prázdny.
Future<void> _inFolder(Directory dir, String name, Future<void> Function(Directory folder) use) async {
  final folder = Directory('${dir.path}/$name');
  if (folder.existsSync()) folder.deleteSync(recursive: true);
  folder.createSync();
  try {
    await use(folder);
  } finally {
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  }
}

/// Body všetkých trás treba dočítať zo súborov, preto mimo hlavného vlákna.
String _gpx(({String dir, List<String> ids, double hideM}) job) =>
    gpx([for (final id in job.ids) Track.parse(id, File('${job.dir}/$id.track').readAsStringSync())], hideM: job.hideM);

const _databaseParts = ['', '-journal', '-wal', '-shm'];
const _broken = 'befitting-poskodena-';

/// Odloží databázu, ktorá sa nedá otvoriť, a novú naplní zo zálohy [b]. Bez nej začne appka s prázdnou.
///
/// Nezmaže nič: poškodená databáza zostane pod iným názvom a trasy, fotky a nastavenia, ktoré v telefóne
/// sú, majú prednosť pred zálohou, lebo sú novšie. Keď záloha nesedí, vráti sa všetko späť.
Future<void> recover(Directory dir, Backup? b) async {
  final db = '${dir.path}/${AppData.databaseFile}';
  final aside = '${dir.path}/$_broken${DateTime.now().millisecondsSinceEpoch}.db';
  void move(String from, String to) {
    for (final part in _databaseParts) {
      final f = File('$from$part');
      if (f.existsSync()) f.renameSync('$to$part');
    }
  }

  if (b == null) return move(db, aside);
  await _unpacked(dir, b, (u) async {
    move(db, aside);
    try {
      final fresh = BefittingDb.file(File(db));
      try {
        await fresh.loadParts(u.parts, format: b.format, schema: b.schema);
      } finally {
        await fresh.close();
      }
    } on Object {
      for (final part in _databaseParts) {
        final f = File('$db$part');
        if (f.existsSync()) f.deleteSync();
      }
      move(aside, db);
      rethrow;
    }
    u.moveTo(dir, keep: true);
  });
}

/// Podklady k chybe databázy: celé znenie chyby a poškodený súbor.
Future<void> writeTrouble(File to, Directory dir, Object error) => _inFolder(dir, 'chyba', (folder) async {
  final text = File('${folder.path}/chyba.txt');
  await text.writeAsString('$error\n${Platform.operatingSystemVersion}\n');
  final files = {'chyba.txt': text.path};
  for (final part in _databaseParts) {
    final name = '${AppData.databaseFile}$part';
    if (File('${dir.path}/$name').existsSync()) files[name] = '${dir.path}/$name';
  }
  await compute(_zip, (to: to.path, files: files, password: null, stop: null));
});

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

  Future<void> writeBackup(File to, {String? password}) => _inFolder(dir, 'zaloha', (folder) async {
    await Directory('${folder.path}/db').create();
    final counts = {'meals': 0, 'activities': 0, 'body_measures': 0};
    final files = {_head: '${folder.path}/$_head'};
    var n = 0;
    await db.dumpParts((part) async {
      final name = _partName(n++);
      files[name] = '${folder.path}/$name';
      await File(files[name]!).writeAsString(jsonEncode(part));
      counts.update(part['table']! as String, (c) => c + (part['rows']! as List).length, ifAbsent: () => 0);
    });
    await File(files[_head]!).writeAsString(
      jsonEncode({
        'app': 'befitting',
        'created': DateTime.now().millisecondsSinceEpoch,
        'format': backupFormat,
        'schema': db.schemaVersion,
        'counts': counts,
        // Staršia appka podľa neho spozná zálohu a povie, že je z novšej verzie.
        'tables': <String, Object?>{},
      }),
    );
    for (final f in [..._filesIn('.'), ..._filesIn('tracks'), ..._filesIn('photos')]) {
      final name = f.path.replaceAll(r'\', '/').split('/');
      final key = switch (name[name.length - 2]) {
        'tracks' || 'photos' => name.skip(name.length - 2).join('/'),
        _ => name.last,
      };
      if (_known.hasMatch(key)) files[key] = f.path;
    }
    final stop = File('${folder.path}/stop');
    stopZip = stop.createSync;
    try {
      if (stopped) stopZip!();
      await compute(_zip, (to: to.path, files: files, password: password, stop: stop.path));
    } finally {
      stopZip = null;
    }
  });

  /// Zapne týždennú zálohu a prvú spraví hneď, aby sa ukázalo, že priečinok aj heslo fungujú.
  Future<bool> startWeekly({required String uri, required String folder, required String password}) async {
    await keys.writeBackupPassword(password);
    weekly = (uri: uri, folder: folder, last: null, failed: false);
    weeklyTried = null;
    return await backUpWeekly(DateTime.now()) ?? false;
  }

  Future<void> stopWeekly() async {
    weekly = null;
    await keys.writeBackupPassword(null);
  }

  /// Spraví zálohu, ak od poslednej prešiel týždeň. `null` = netreba alebo sa práve zaznamenáva.
  Future<bool?> backUpWeekly(DateTime now) async {
    final w = weekly;
    if (w == null) return null;
    if (w.last case final last? when now.difference(last) < AppData.weeklyPause && !now.isBefore(last)) return null;
    if (weeklyTried case final t? when now.difference(t).abs() < AppData.weeklyRetry) return null;
    weeklyTried = now;
    if ((await Tracking.status()).state != 'IDLE') {
      weeklyTried = null;
      return null;
    }
    final part = Directory('${dir.path}/tyzdenna');
    try {
      final password = await keys.readBackupPassword();
      // Po obnove v novom telefóne heslo chýba. Nechránená záloha by do cudzieho priečinka ísť nesmela.
      if (password == null) throw FileSystemException(tr('Chýba heslo'));
      await part.create();
      final file = File('${part.path}/befitting-tyzdenna-${AppData.dayKeyOf(now)}.zip');
      await writeBackup(file, password: password);
      await Tracking.saveToFolder(w.uri, file.path);
      weekly = (uri: w.uri, folder: w.folder, last: now, failed: false);
      return true;
    } on Exception {
      if (stopped) return null;
      weekly = (uri: w.uri, folder: w.folder, last: w.last, failed: true);
      return false;
    } finally {
      if (part.existsSync()) part.deleteSync(recursive: true);
    }
  }

  /// Nahradí všetko obsahom zálohy. Doterajší stav sa predtým odloží, vráti ho [undoRestore].
  Future<void> restore(Backup b) => _replace(b, () async {
    final part = File('${_undo.path}.part');
    await writeBackup(part);
    await part.rename(_undo.path);
  });

  Future<void> undoRestore() async {
    await _replace(await readBackup(_undo.path));
    await _undo.delete();
    changed();
  }

  /// [before] sa spraví, až keď je záloha [b] celá rozbalená a overená.
  Future<void> _replace(Backup b, [Future<void> Function()? before]) => _unpacked(dir, b, (u) async {
    await before?.call();
    // Najprv databáza: ak záloha nesedí, súbory zostanú pôvodné.
    await db.loadParts(u.parts, format: b.format, schema: b.schema);
    _deleteFiles();
    u.moveTo(dir, keep: false);
    await _reopen();
  });

  void _deleteFiles() {
    for (final f in [..._filesIn('tracks'), ..._filesIn('photos')]) {
      f.deleteSync();
    }
    for (final name in ['settings.json', 'voice.json', Tracking.trackResults]) {
      final f = File('${dir.path}/$name');
      if (f.existsSync()) f.deleteSync();
    }
  }

  Future<void> _reopen() async {
    Tracking.reread();
    await reload();
    await movement.refresh();
  }

  /// Zmaže všetko vrátane kľúčov AI.
  ///
  /// Z priečinka appky zmizne všetko okrem práve otvorenej databázy, tá sa vyprázdni. Zoznam toho, čo zmazať, by
  /// zostarol: už raz v ňom chýbali fotky zdieľané z iných appiek a mapa miest, kde sa chodilo.
  Future<void> wipe() async {
    await db.wipe();
    for (final f in dir.listSync()) {
      if (_databaseParts.any((part) => f.uri.pathSegments.last == '${AppData.databaseFile}$part')) continue;
      f.deleteSync(recursive: true);
    }
    await keys.writeFacts(null);
    if (provider == LlmProvider.chatgpt) await forgetKey();
    for (final p in LlmProvider.values) {
      await keys.write(p, null);
    }
    await keys.writeBackupPassword(null);
    await Tracking.forgetSteps();
    await _reopen();
  }

  Future<void> writeCsv(File to) async {
    final a = Archive();
    for (final MapEntry(:key, :value) in (await db.csvFiles(today)).entries) {
      a.addFile(ArchiveFile.string(key, value));
    }
    await to.writeAsBytes(ZipEncoder().encodeBytes(a), flush: true);
  }

  Future<void> writeGpx(File to, {required bool hideHome}) async {
    await movement.refresh();
    final ids = [
      for (final t in movement.tracks)
        if (t.kind == TrackKind.walk && t.outside) t.id,
    ];
    final text = await compute(_gpx, (dir: movement.status!.tracksDir, ids: ids, hideM: hideHome ? 200.0 : 0.0));
    await to.writeAsString(text, flush: true);
  }
}
