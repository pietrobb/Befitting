import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('befitting/tracking');

/// Čo sledovaniu bráni a ako sa to napraví ([fix] je kľúč pre natívnu časť, `null` = nedá sa).
class TrackingProblem {
  const TrackingProblem(this.text, [this.fix]);

  final String text;
  final String? fix;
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
  Map<String, int> get stepDays =>
      (_raw['stepDays'] as Map?)?.cast<String, int>() ?? const {};
  String get today => _raw['today'] as String? ?? '';

  /// `null`, keď kroky nemá kto rátať.
  int? get stepsToday => enabled && _is('activity') && _is('stepCounter')
      ? stepDays[today] ?? 0
      : null;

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
      TrackingProblem(
        tr('Poloha musí byť povolená „Vždy“, inak sa záznam nespustí sám.'),
        'background',
      ),
    if (!_is('activity'))
      TrackingProblem(
        tr('Chýba povolenie fyzickej aktivity (kroky).'),
        'activity',
      ),
    // Na iPhone bežiaci záznam ukazuje systém sám.
    if (!_is('notifications') && _raw['flavor'] != 'iphone')
      TrackingProblem(
        tr('Bez upozornení nevidno, že záznam beží.'),
        'notifications',
      ),
    if (!_is('battery'))
      TrackingProblem(
        tr('Šetrenie batérie môže sledovanie zastaviť.'),
        'battery',
      ),
    if (!_is('gpsOn'))
      TrackingProblem(tr('Poloha je v telefóne vypnutá.'), 'gpsOn'),
    if (!_is('stepCounter'))
      TrackingProblem(tr('Telefón nemá krokomer, chôdzu sám nerozpozná.')),
    if (!_is('barometer'))
      TrackingProblem(
        tr('Telefón nemá barometer, stúpanie sa zatiaľ nezmeria.'),
      ),
    if (_raw['error'] case final String e)
      TrackingProblem(tr('Chyba systému: {0}', [e]), 'settings'),
  ];
}

abstract final class Tracking {
  static Future<TrackingStatus> status() async => TrackingStatus(
    await _channel.invokeMapMethod<String, Object?>('status') ?? const {},
  );

  static Future<void> setEnabled(bool on) =>
      _channel.invokeMethod('setEnabled', on);
  static Future<bool> goOut(Sport sport) async =>
      await _channel.invokeMethod<bool>('goOut', sport.name.toUpperCase()) ??
      false;
  static Future<void> stop() => _channel.invokeMethod('stop');
  static Future<void> fix(String what) => _channel.invokeMethod('fix', what);

  /// Rozpoznanie reči telefónu, `null` = používateľ ho zavrel.
  static Future<String?> dictate() => _channel.invokeMethod<String>('dictate');

  /// Čiarový kód z čítačky ZXing, len v zostave foss, `null` = používateľ čítačku zavrel.
  static Future<String?> scan() => _channel.invokeMethod<String>('scan');
  static Future<void> share() => _channel.invokeMethod('share');

  /// Prázdny priečinok, z ktorého sa dá súbor uložiť alebo poslať.
  static Future<String> exportDir() async =>
      (await _channel.invokeMethod<String>('exportDir'))!;

  /// Uloží súbor tam, kde si používateľ vyberie, `false` = rozmyslel si to.
  static Future<bool> saveFile(String path) async =>
      await _channel.invokeMethod<String>('saveFile', path) != null;

  /// Kópia fotky v galérii telefónu, v albume Befitting.
  static Future<void> saveToGallery(String path) =>
      _channel.invokeMethod('saveToGallery', path);
  static Future<void> sendFile(String path) =>
      _channel.invokeMethod('sendFile', path);

  /// Kópia súboru, ktorý používateľ vybral, `null` = žiadny.
  static Future<String?> openFile() =>
      _channel.invokeMethod<String>('openFile');

  /// Priečinok, do ktorého smie appka natrvalo zapisovať, `null` = používateľ si to rozmyslel.
  static Future<({String uri, String name})?> pickFolder() async {
    final r = await _channel.invokeMapMethod<String, String>('pickFolder');
    return r == null ? null : (uri: r['uri']!, name: r['name']!);
  }

  static Future<void> saveToFolder(String folder, String path) =>
      _channel.invokeMethod('saveToFolder', {'folder': folder, 'path': path});

  /// Zmaže napočítané kroky a denník batérie, ktoré vedie natívna časť.
  static Future<void> forgetSteps() => _channel.invokeMethod('forgetSteps');

  /// Čo telefón potrebuje vedieť bez otvorenej appky: widget na ploche a či treba pripomínať.
  static Future<void> today({
    required String day,
    required int kcal,
    required int? goal,
    required bool weighed,
    required bool closed,
  }) => _channel.invokeMethod('today', {
    'day': day,
    'kcal': kcal,
    'goal': goal,
    'weighed': weighed,
    'closed': closed,
  });

  /// Časy pripomienok v minútach od polnoci, `null` = vypnutá.
  static Future<void> reminders({int? weigh, int? close}) =>
      _channel.invokeMethod('reminders', {'weigh': weigh, 'close': close});

  /// Tlačidlo widgetu, ktorým sa appka otvorila: `meal`, `goOut` alebo `null`. Vráti ho len raz.
  static Future<String?> launchedBy() =>
      _channel.invokeMethod<String>('launchedBy');

  /// Jazyk upozornení, widgetu a diktovania.
  static Future<void> setLanguage(String code) =>
      _channel.invokeMethod('language', code);

  /// Zavrie prehliadač otvorený nad appkou, napríklad po prihlásení.
  static Future<void> comeBack() => _channel.invokeMethod('comeBack');
  static Future<void> delete(String id) => _channel.invokeMethod('delete', id);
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

  static Future<String> read(String dir, String id) =>
      File('$dir/$id.track').readAsString();

  /// Uloží ukončenú trasu. Cez dočasný súbor, aby pád uprostred nezničil pôvodný.
  static Future<void> write(String dir, String id, String text) async {
    await Directory(dir).create(recursive: true);
    final part = File('$dir/$id.track.tmp');
    await part.writeAsString(text, flush: true);
    await part.rename('$dir/$id.track');
    // Čas zmeny súboru je len na sekundy, druhá zmena v tej istej by sa nespoznala.
    _read.removeWhere((path, _) => path.endsWith('$id.track'));
  }

  static final _read = <String, (DateTime, Track)>{};

  /// Po výmene súborov trás.
  static void reread() => _read.clear();

  /// Trasy od najnovšej, zo súborov sa čítajú len zmenené. Nečitateľný súbor nesmie skryť ostatné.
  static Future<List<Track>> tracks(String dir) async {
    final d = Directory(dir);
    if (!d.existsSync()) return [];
    final out = <Track>[];
    for (final f in d.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.track'),
    )) {
      try {
        final changed = f.lastModifiedSync();
        var known = _read[f.path];
        if (known?.$1 != changed) {
          final id = f.uri.pathSegments.last.replaceAll('.track', '');
          known = _read[f.path] = (
            changed,
            Track.parse(id, await f.readAsString()),
          );
        }
        out.add(known!.$2);
      } on FormatException {
        continue;
      }
    }
    return out..sort((a, b) => b.startMs.compareTo(a.startMs));
  }

  static Future<BatteryReport> battery(String tracksDir) async {
    final f = File('${Directory(tracksDir).parent.path}/diag.csv');
    return BatteryReport.parse(f.existsSync() ? await f.readAsString() : '');
  }
}
