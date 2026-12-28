import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/foundation.dart';

import 'app_data.dart';
import 'draft.dart';
import 'outbox.dart';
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
final _known = RegExp(r'^(settings\.json|voice\.json|tracks/[\w-]+\.(track|\d+\.trash)|photos/[\w-]+\.jpg)$');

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
    if (json == null) throw FormatException(tr('Toto nie je záloha appky Befitting.'));
    final data = jsonDecode(utf8.decode(json.content)) as Map<String, Object?>;
    if (data['tables'] is! Map) throw FormatException(tr('Toto nie je záloha appky Befitting.'));
    return Backup(data, {
      for (final f in a.files)
        if (f.isFile && _known.hasMatch(f.name)) f.name: f.content,
    });
  } on ArchivePasswordException {
    throw WrongPassword();
  } on ArchiveException {
    throw FormatException(tr('Súbor sa nedá prečítať. Nie je to záloha alebo je poškodený.'));
  }
}

/// Body všetkých trás treba dočítať zo súborov, preto mimo hlavného vlákna.
String _gpx(({String dir, List<String> ids, double hideM}) job) =>
    gpx([for (final id in job.ids) Track.parse(id, File('${job.dir}/$id.track').readAsStringSync())], hideM: job.hideM);

Future<Backup> readBackup(String path, {String? password}) => compute(_unzip, (path, password));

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

  move(db, aside);
  if (b == null) return;
  try {
    final fresh = BefittingDb.file(File(db));
    try {
      await fresh.load(b.data);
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
  for (final MapEntry(:key, :value) in b.files.entries) {
    final f = File('${dir.path}/$key');
    if (f.existsSync()) continue;
    await f.parent.create(recursive: true);
    await f.writeAsBytes(value, flush: true);
  }
}

/// Podklady k chybe databázy: celé znenie chyby a poškodený súbor.
Future<void> writeTrouble(File to, Directory dir, Object error) =>
    compute(_zipTrouble, (to.path, dir.path, '$error\n${Platform.operatingSystemVersion}\n'));

void _zipTrouble((String, String, String) job) {
  final (to, dir, error) = job;
  final a = Archive()..addFile(ArchiveFile.string('chyba.txt', error));
  for (final part in _databaseParts) {
    final f = File('$dir/${AppData.databaseFile}$part');
    if (f.existsSync()) a.addFile(ArchiveFile.bytes('${AppData.databaseFile}$part', f.readAsBytesSync()));
  }
  File(to).writeAsBytesSync(ZipEncoder().encodeBytes(a), flush: true);
}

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
    if (w.last case final last? when now.difference(last) < const Duration(days: 7) && !now.isBefore(last)) return null;
    if (weeklyTried case final t? when now.difference(t).abs() < const Duration(hours: 6)) return null;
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
      weekly = (uri: w.uri, folder: w.folder, last: w.last, failed: true);
      return false;
    } finally {
      if (part.existsSync()) part.deleteSync(recursive: true);
    }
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

  /// Zmaže všetko vrátane kľúčov AI a odloženého stavu pred obnovou.
  Future<void> wipe() async {
    await db.wipe();
    _deleteFiles();
    MealDraft(dir).clear();
    outbox.clear();
    await keys.writeFacts(null);
    if (canUndoRestore) _undo.deleteSync();
    for (final f in _filesIn('.')) {
      if (f.uri.pathSegments.last.startsWith(_broken)) f.deleteSync();
    }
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
