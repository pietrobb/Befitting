import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('befitting/tracking');

/// Čo sledovaniu bráni a ako sa to napraví ([fix] je kľúč pre natívnu časť, `null` = nedá sa).
class TrackingProblem {
  const TrackingProblem(this.text, [this.fix]);

  final String text;
  final String? fix;
}

/// Snímač tepu. [state] je `ready`, `off`, `denied` alebo `missing`.
class HeartStatus {
  const HeartStatus(this._raw);

  final Map<Object?, Object?> _raw;

  String get state => _raw['state'] as String? ?? 'missing';

  /// Vybraný snímač, `null` = žiadny.
  String? get name => _raw['name'] as String?;
  bool get connected => _raw['connected'] == true;
  bool get searching => _raw['searching'] == true;

  /// Tep za minútu práve teraz.
  int? get bpm => _raw['bpm'] as int?;
  List<({String address, String name})> get found => [
    for (final f in (_raw['found'] as List?) ?? const [])
      (address: (f as Map)['address'] as String, name: f['name'] as String),
  ];
}

class TrackingStatus {
  const TrackingStatus(this._raw);

  final Map<String, Object?> _raw;

  bool _is(String key) => _raw[key] == true;

  bool get enabled => _is('enabled');
  bool get notificationsAllowed => _is('notifications');
  bool get recording => state == 'RECORDING' || state == 'PAUSED';
  String get state => _raw['state'] as String? ?? 'IDLE';
  String get tracksDir => _raw['tracksDir'] as String? ?? '';
  String get phone => tr('{0} · zostava {1}', [_raw['phone'], _raw['flavor']]);

  /// Kroky podľa dní vrátane dneška, kľúč je RRRR-MM-DD. Deň sa končí o 4:00.
  Map<String, int> get stepDays => (_raw['stepDays'] as Map?)?.cast<String, int>() ?? const {};
  String get today => _raw['today'] as String? ?? '';

  /// `null`, keď kroky nemá kto rátať.
  int? get stepsToday => enabled && _is('activity') && _is('stepCounter') ? stepDays[today] ?? 0 : null;

  HeartStatus get heart => HeartStatus(_raw['heart'] as Map? ?? const {});

  /// Systém zastavil službu, ktorá mala bežať.
  bool get stoppedBySystem => enabled && !_is('serviceRunning');

  String get headline => switch (state) {
    'CANDIDATE' => tr('Overujem chôdzu'),
    'RECORDING' => tr('Zaznamenávam trasu'),
    'PAUSED' => tr('Pauza, bez pohybu sa záznam sám uloží'),
    _ when !enabled => tr('Automatické sledovanie je vypnuté'),
    _ when stoppedBySystem => tr('Sledovanie zastavil systém'),
    _ => tr('Čakám na chôdzu'),
  };

  /// Poradie je dôležité: poloha „vždy“ sa dá povoliť až po bežnej polohe.
  List<TrackingProblem> get problems => [
    if (!_is('location'))
      TrackingProblem(tr('Chýba povolenie presnej polohy.'), 'location')
    else if (!_is('background'))
      TrackingProblem(tr('Poloha musí byť povolená „Vždy“, inak sa záznam nespustí sám.'), 'background'),
    if (!_is('activity')) TrackingProblem(tr('Chýba povolenie fyzickej aktivity (kroky).'), 'activity'),
    // Na iPhone bežiaci záznam ukazuje systém sám.
    if (!_is('notifications') && _raw['flavor'] != 'iphone')
      TrackingProblem(tr('Bez upozornení nevidno, že záznam beží.'), 'notifications'),
    if (!_is('battery')) TrackingProblem(tr('Šetrenie batérie môže sledovanie zastaviť.'), 'battery'),
    if (!_is('gpsOn')) TrackingProblem(tr('Poloha je v telefóne vypnutá.'), 'gpsOn'),
    if (!_is('stepCounter')) TrackingProblem(tr('Telefón nemá krokomer, chôdzu sám nerozpozná.')),
    if (!_is('barometer')) TrackingProblem(tr('Telefón nemá barometer, stúpanie sa odhadne z výšok terénu.')),
    if (_raw['error'] case final String e) TrackingProblem(tr('Chyba systému: {0}', [e]), 'settings'),
  ];
}

abstract final class Tracking {
  /// Keď práve beží práca bez obrazovky, telefón ju najprv ukončí a odpovie až potom. Dáta tak má otvorené vždy len jeden.
  static Future<TrackingStatus> status() async =>
      TrackingStatus(await _channel.invokeMapMethod<String, Object?>('status') ?? const {});

  static Future<void> setEnabled(bool on) => _channel.invokeMethod('setEnabled', on);
  static Future<bool> goOut(Sport sport) async =>
      await _channel.invokeMethod<bool>('goOut', sport.name.toUpperCase()) ?? false;
  static Future<void> stop() => _channel.invokeMethod('stop');
  static Future<void> fix(String what) => _channel.invokeMethod('fix', what);

  /// Snímač tepu: `open` a `close` obrazovky, `search`, `pick`, `forget`, `allow`, `turnOn`, inak len stav.
  static Future<HeartStatus> heart(String what, {String? address, String? name}) async => HeartStatus(
    await _channel.invokeMapMethod<Object?, Object?>('heart', {'do': what, 'address': address, 'name': name}) ??
        const {},
  );

  /// Otázka na povolenie upozornení. Ukáže sa len raz, ďalšie volania nespravia nič.
  static Future<void> askNotifications() => _channel.invokeMethod('askNotifications');

  /// Rozpoznanie reči telefónu, `null` = používateľ ho zavrel.
  static Future<String?> dictate() => _channel.invokeMethod<String>('dictate');

  /// Čiarový kód z čítačky ZXing, len v zostave foss, `null` = používateľ čítačku zavrel.
  static Future<String?> scan() => _channel.invokeMethod<String>('scan');
  static Future<void> share() => _channel.invokeMethod('share');

  /// Prázdny priečinok, z ktorého sa dá súbor uložiť alebo poslať.
  static Future<String> exportDir() async => (await _channel.invokeMethod<String>('exportDir'))!;

  /// Uloží súbor tam, kde si používateľ vyberie, `false` = rozmyslel si to.
  static Future<bool> saveFile(String path) async => await _channel.invokeMethod<String>('saveFile', path) != null;

  /// Kópia fotky v galérii telefónu, v albume Befitting.
  static Future<void> saveToGallery(String path) => _channel.invokeMethod('saveToGallery', path);
  static Future<void> sendFile(String path) => _channel.invokeMethod('sendFile', path);

  /// Kópia súboru, ktorý používateľ vybral, `null` = žiadny.
  static Future<String?> openFile() => _channel.invokeMethod<String>('openFile');

  /// Priečinok, do ktorého smie appka natrvalo zapisovať, `null` = používateľ si to rozmyslel.
  static Future<({String uri, String name})?> pickFolder() async {
    final r = await _channel.invokeMapMethod<String, String>('pickFolder');
    return r == null ? null : (uri: r['uri']!, name: r['name']!);
  }

  static Future<void> saveToFolder(String folder, String path) =>
      _channel.invokeMethod('saveToFolder', {'folder': folder, 'path': path});

  /// Zmaže napočítané kroky, denník batérie a dočasné súbory, ktoré vedie natívna časť.
  static Future<void> forgetSteps() => _channel.invokeMethod('forgetSteps');

  /// Čo telefón potrebuje vedieť bez otvorenej appky: widget na ploche, či treba pripomínať, koľko jedál čaká na AI
  /// a kedy má prísť týždenná záloha.
  static Future<void> today({
    required String day,
    required int kcal,
    required int? goal,
    required bool weighed,
    required bool closed,
    required int unconfirmed,
    required List<({String id, String name})> favorites,
    required int waiting,
    required DateTime? backupAt,
  }) => _channel.invokeMethod('today', {
    'day': day,
    'kcal': kcal,
    'goal': goal,
    'weighed': weighed,
    'closed': closed,
    'unconfirmed': unconfirmed,
    'favorites': [
      for (final f in favorites) {'id': f.id, 'name': f.name},
    ],
    'waiting': waiting,
    'backupAt': backupAt?.millisecondsSinceEpoch,
  });

  /// Práca, ktorú si telefón vypýta sám: [work] dostane `meals` alebo `backup` a vráti, či ju treba skúsiť znova.
  /// Po [stop] musí byť databáza zatvorená.
  static void onWork(Future<bool> Function(String job) work, {Future<void> Function()? stop}) =>
      _channel.setMethodCallHandler(
        (call) async => switch (call.method) {
          'work' => await work(call.arguments as String),
          'stop' => await stop?.call(),
          _ => throw MissingPluginException(call.method),
        },
      );

  /// Časy pripomienok v minútach od polnoci, `null` = vypnutá.
  static Future<void> reminders({int? weigh, int? close, int? confirm}) =>
      _channel.invokeMethod('reminders', {'weigh': weigh, 'close': close, 'confirm': confirm});

  /// Tlačidlo widgetu, ktorým sa appka otvorila: `meal`, `goOut`, `confirm`, `favorite:` s id jedla alebo `null`. Vráti ho len raz.
  static Future<String?> launchedBy() => _channel.invokeMethod<String>('launchedBy');

  /// Jazyk upozornení, widgetu a diktovania.
  static Future<void> setLanguage(String code) => _channel.invokeMethod('language', code);

  /// Vzhľad okna pred štartom appky, `null` = podľa telefónu.
  static Future<void> setLook({required bool? dark}) => _channel.invokeMethod('look', dark);

  /// Zavrie prehliadač otvorený nad appkou, napríklad po prihlásení.
  static Future<void> comeBack() => _channel.invokeMethod('comeBack');

  /// Zmaže súbor trasy natrvalo.
  static Future<void> delete(String id) => _channel.invokeMethod('delete', id);

  /// Odloží súbor ukončenej trasy do koša. Služba ani zoznam trás ho už nevidia, čas zmazania je v názve.
  static Future<void> trash(String dir, String id, DateTime now) async {
    final f = File('$dir/$id.track');
    if (f.existsSync()) await f.rename('$dir/$id.${now.millisecondsSinceEpoch}.trash');
  }

  /// Zmazané trasy, ktoré sa ešte dajú vrátiť.
  static Future<List<({Track track, DateTime at})>> trashed(String dir) async {
    final d = Directory(dir);
    if (!d.existsSync()) return const [];
    return [
      for (final f in d.listSync().whereType<File>())
        if (_trashed.firstMatch(f.uri.pathSegments.last) case final m?)
          (
            track: Track.parse(m[1]!, await f.readAsString()),
            at: DateTime.fromMillisecondsSinceEpoch(int.parse(m[2]!)),
          ),
    ];
  }

  /// Vráti súbor trasy z koša.
  static Future<void> untrash(String dir, String id, DateTime at) =>
      File('$dir/$id.${at.millisecondsSinceEpoch}.trash').rename('$dir/$id.track');

  static final _trashed = RegExp(r'^(.+)\.(\d+)\.trash$');

  /// Natrvalo zmaže súbory, ktoré sú v koši rovnako dlho ako záznamy, čo maže [BefittingDb.purge].
  static void purge(String dir, DateTime now) {
    final d = Directory(dir);
    if (!d.existsSync()) return;
    final limit = now.subtract(const Duration(days: BefittingDb.trashDays)).millisecondsSinceEpoch;
    for (final f in d.listSync().whereType<File>()) {
      final at = _trashed.firstMatch(f.uri.pathSegments.last)?[2];
      if (at != null && int.parse(at) <= limit) f.deleteSync();
    }
  }

  static Future<void> decide(String id, {required bool keep}) =>
      _channel.invokeMethod('decide', {'id': id, 'keep': keep});

  /// Orezanie sa len pripíše, pôvodné body v súbore zostanú. Bez [range] sa trasa vráti celá.
  static Future<void> trim(String dir, String id, (int, int)? range) async {
    final lines = [
      for (final l in (await read(dir, id)).trimRight().split('\n'))
        if (!l.startsWith('T;')) l,
      if (range case (final from, final to)?) 'T;$from;$to',
    ];
    await write(dir, id, '${lines.join('\n')}\n');
  }

  static Future<String> read(String dir, String id) => File('$dir/$id.track').readAsString();

  /// Uloží ukončenú trasu. Cez dočasný súbor, aby pád uprostred nezničil pôvodný.
  static Future<void> write(String dir, String id, String text) async {
    await Directory(dir).create(recursive: true);
    final part = File('$dir/$id.track.tmp');
    await part.writeAsString(text, flush: true);
    await part.rename('$dir/$id.track');
    _filesIn(dir).forget(id);
  }

  /// Pripíše výšky terénu a vráti, či súbor ešte je. Číta aj zapisuje naraz, aby neprepísal orezanie spravené medzitým.
  static bool addTerrain(String dir, String id, List<HeightSample> heights) {
    final f = File('$dir/$id.track');
    if (!f.existsSync()) return false;
    File('${f.path}.tmp')
      ..writeAsStringSync(withTerrain(f.readAsStringSync(), heights), flush: true)
      ..renameSync(f.path);
    _filesIn(dir).forget(id);
    return true;
  }

  static TrackFiles? _files;
  static TrackFiles _filesIn(String dir) =>
      _files?.dir == dir ? _files! : _files = TrackFiles(dir, File('${Directory(dir).parent.path}/$trackResults'));

  /// Výsledky trás vedľa ich priečinka. Dajú sa kedykoľvek vypočítať znova, v zálohe nie sú.
  static const trackResults = 'tracks.json';

  /// Po výmene súborov trás a zmazaní [trackResults].
  static void reread() => _files = null;

  /// Trasy od najnovšej, zo súborov sa čítajú len zmenené.
  static Future<List<Track>> tracks(String dir) => _filesIn(dir).load();

  static (String, BatteryLog)? _battery;

  static Future<BatteryReport> battery(String tracksDir) {
    final path = '${Directory(tracksDir).parent.path}/diag.csv';
    if (_battery?.$1 != path) _battery = (path, BatteryLog(File(path)));
    return _battery!.$2.load();
  }
}
