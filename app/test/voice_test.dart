import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:befitting/tracking.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter_test/flutter_test.dart';

String packOf(Persona p) => File('assets/voices/${p.name}.json').readAsStringSync();
final pack = packOf(Persona.komornik);
Voice everyone() => Voice(pack, {
  for (final p in [Persona.hrdina, Persona.krcmar, Persona.kazatel]) p: packOf(p),
});
String linesOf(List<(String, String)> lines) => jsonEncode({
  'lines': [
    for (final (situation, sk) in lines) {'situation': situation, 'sk': sk},
  ],
});
const running = TrackingStatus({'enabled': true, 'serviceRunning': true});
const stopped = TrackingStatus({'enabled': true});
final now = DateTime(2026, 12, 27, 18);

/// Okruh dlhý asi [km], v polovici [topM] a na konci [endM] metrov nad štartom.
Track walk(DateTime at, {double topM = 0, double endM = 0, double km = 2}) {
  final start = at.millisecondsSinceEpoch;
  final r = km * 1000 / (2 * pi) / 111195;
  final b = StringBuffer('S;$start;0;${at.timeZoneOffset.inMinutes}\n');
  for (var i = 0; i <= 120; i++) {
    final a = 2 * pi * i / 120;
    final t = start + i * 15000;
    b.writeln('P;$t;${r * sin(a)};${r * cos(a)};5;;');
    b.writeln('B;$t;${1013.25 - (topM * sin(a / 2) + endM * i / 120) / 8.3}');
  }
  b.writeln('E;${start + 1800000};WALK;still');
  return Track.parse('$start', '$b');
}

List<String> situations(TrackingStatus s, Track? t, [List<Track>? all]) => [
  for (final (name, _) in cuesFor(s, t, all ?? [?t], now)) name,
];

void main() {
  final morning = DateTime(2026, 12, 27, 8);
  final hill = walk(morning, topM: 80);
  final flat = walk(DateTime(2026, 12, 27, 15));

  test('hlášky sa v súbore neopakujú, majú rovnaké premenné a drsné aj slušné znenie', () {
    for (final p in Persona.values.where((p) => p != Persona.nobody)) {
      final lines = (jsonDecode(packOf(p)) as Map)['lines'] as List;
      expect({for (final l in lines) l['sk']}, hasLength(lines.length), reason: p.name);
      Set<String> vars(Object? text) => {for (final m in RegExp(r'\{\w+\}').allMatches(text! as String)) m[0]!};
      for (final l in lines) {
        expect(vars(l['sk']), vars(l['en']), reason: l['sk'] as String);
        expect(l['strong_language'] == true, l['sk_clean'] != null && l['en_clean'] != null, reason: l['sk'] as String);
      }
    }
  });

  test('jazyk má preložené všetky hlášky alebo zatiaľ žiadnu', () {
    Map<String, Object?> read(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
    List<String> slots(String text) => [for (final m in RegExp(r'\{\w+\}').allMatches(text)) m[0]!]..sort();
    final done = read('assets/i18n/en.json');
    final source = {
      for (final p in Persona.values.where((p) => p != Persona.nobody))
        for (final l in read('assets/voices/${p.name}.json')['lines'] as List)
          for (final text in [l['sk'], l['sk_clean']])
            if (text is String && !done.containsKey(text)) text,
    };
    for (final language in languages.keys.where((l) => l != 'sk' && l != 'en')) {
      final lines = read('assets/voice_lines/$language.json');
      if (lines.isEmpty) continue;
      expect(lines.keys.toSet(), source, reason: language);
      for (final MapEntry(:key, :value) in lines.entries) {
        expect((value as String).trim(), isNotEmpty, reason: '$language: $key');
        expect(slots(value), slots(key), reason: '$language: $key');
      }
    }
  });

  test('hláška platí len pri splnenej podmienke', () {
    expect(situations(running, hill), ['hilly_loop', 'steep_climb', 'elevation_found', 'walk_done']);
    expect(situations(running, flat), ['walk_done']);
    expect(situations(running, walk(morning, km: 5.2)), ['long_walk', 'walk_done']);
    expect(situations(running, walk(morning, endM: 60)), ['steep_climb', 'elevation_found', 'walk_saved', 'walk_done']);
    expect(situations(running, walk(morning, endM: -60)), ['walk_done']);
    expect(situations(running, walk(morning, topM: 80, endM: -60)), isNot(contains('walk_saved')));
    expect(situations(running, flat, [flat, hill]), ['second_walk', 'walk_done']);
    expect(situations(running, hill, [flat, hill]), isNot(contains('second_walk')));
    expect(situations(running, Track.parse('x', 'S;0;1;60\n')), ['walk_start']);
    expect(situations(running, Track.parse('x', 'S;0;0;60\n')), isEmpty);
    expect(situations(running, Track.parse('x', 'S;0;1;60\nE;600000;ASK;user\n')), isEmpty);
    expect(situations(running, null), isEmpty);
  });

  test('„druhá prechádzka dnes“ na druhý deň neplatí', () {
    final cues = cuesFor(running, flat, [flat, hill], now.add(const Duration(days: 1)));
    expect(cues.map((c) => c.$1), ['walk_done']);
  });

  test('zastavenie systémom má prednosť pred pochvalou', () {
    expect(situations(stopped, hill), ['tracking_stopped_by_system']);
  });

  test('čísla sa doplnia z trasy', () {
    final v = Voice(pack);
    final long = walk(morning, endM: 80, km: 5.2);
    final saved = cuesFor(running, long, [long], now).where((c) => c.$1 == 'walk_saved').toList();
    expect(v.say('a', saved, now), 'Nanajvýš náležitá prechádzka. 5,2 km, do kopca.');
    final indoor = Track.parse('x', 'S;0;0;60\nE;720000;INDOOR;still\n');
    expect(v.say('b', cuesFor(running, indoor, [indoor], now), now), 'Dvanásť minút okolo salónu.');
  });

  test('skloňovanie minút', () {
    expect([1, 2, 4, 5, 12, 21, 32, 45, 60, 120].map(minutesInWords), [
      'jedna minúta',
      'dve minúty',
      'štyri minúty',
      'päť minút',
      'dvanásť minút',
      'dvadsaťjeden minút',
      'tridsaťdva minút',
      'štyridsaťpäť minút',
      'šesťdesiat minút',
      '120 minút',
    ]);
  });

  test('tá istá hláška sa inej trase zopakuje až po 14 dňoch, aj po reštarte', () {
    final higher = walk(morning, topM: 80, endM: 40);
    final cues = cuesFor(running, higher, [higher], now);
    final few = linesOf([('walk_saved', 'Uložená'), ('elevation_found', 'Stúpanie'), ('hilly_loop', 'Okruh')]);
    var v = Voice(few);
    final first = v.say('a', cues, now);
    expect(first, 'Okruh');
    expect(v.say('a', cues, now), first);
    expect(v.say('b', cues, now), 'Stúpanie');
    v = Voice(few)..restore(v.memory);
    expect(v.say('c', cues, now), 'Uložená');
    expect(v.say('d', cues, now.add(const Duration(days: 13))), isNull);
    expect(v.say('d', cues, now.add(const Duration(days: 14))), first);
  });

  test('prezeranie starej trasy hlášku neminie', () {
    final cues = cuesFor(running, hill, [hill], now);
    final v = Voice(pack);
    expect(v.say('stara', cues, now, fresh: false), isNull);
    expect(v.say('nova', cues, now), isNotNull);
  });

  test('pes sa spomenie len tomu, kto ho má', () {
    final cues = cuesFor(running, flat, [flat, hill], now);
    final v = Voice(pack);
    String all() => [for (var i = 0; i < 10; i++) v.say('$i', cues, now)].join();
    expect(all(), isNot(contains('Pes')));
    v.hasDog = true;
    expect(v.say('so psom', cues, now), startsWith('Druhá prechádzka dnes. Pes'));
    expect((Voice(pack)..restore(v.memory)).hasDog, isTrue);
  });

  test('každá hláška zoznamu odznie skôr, než sa prvá zopakuje', () {
    final v = Voice(linesOf([for (var i = 0; i < 20; i++) ('day_closed', 'H$i')]));
    final said = [
      for (var day = 0; day < 20; day++) v.say('$day', const [('day_closed', {})], now.add(Duration(days: day))),
    ];
    expect(said.toSet(), {for (var i = 0; i < 20; i++) 'H$i'});
    expect(v.say('20', const [('day_closed', {})], now.add(const Duration(days: 20))), 'H0');
  });

  test('komentátor sa dá vymeniť, voľba prežije reštart a nikto mlčí', () {
    final v = everyone()..chosen = Persona.hrdina;
    const closed = [('day_closed', <String, String>{})];
    expect(v.say('a', closed, now), startsWith('Kuchyňa zaistená'));
    expect((everyone()..restore(v.memory)).who, Persona.hrdina);
    v.chosen = Persona.nobody;
    expect(v.say('a', closed, now), isNull);
    expect((everyone()..restore('{"said":{}}')).who, Persona.komornik);
  });

  test('drsné slovo zaznie len s dovolením', () {
    final v = everyone()..chosen = Persona.krcmar;
    const closed = [('day_closed', <String, String>{})];
    expect(v.say('a', closed, now), isNot(contains('bastard')));
    v.rough = true;
    expect(v.say('a', closed, now), contains('bastard'));
  });

  test('„tučko“ len s dovolením a pri nadváhe', () {
    const room = [('little_room', <String, String>{})];
    for (final p in [Persona.komornik, Persona.hrdina, Persona.krcmar]) {
      final v = everyone()..chosen = p;
      String all() => [for (var i = 0; i < 20; i++) v.say('$i', room, now)].join();
      expect(all(), allOf(isNotEmpty, isNot(contains('tučko'))));
      v.teasing = true;
      expect(all(), isNot(contains('tučko')));
      v.heavy = true;
      expect(all(), contains('tučko'));
    }
  });

  test('kto v jazyku appky nemá hlášky, toho zastúpi komorník', () {
    addTearDown(() => I18n.use('sk', const {}));
    final v = everyone()..chosen = Persona.hrdina;
    I18n.use('en', const {});
    expect(v.who, Persona.hrdina);
    expect(v.say('a', const [('day_closed', {})], now), startsWith('Kitchen secured'));
    I18n.use('de', const {'Deň je uzavretý. Kuchyňa taktiež.': 'Der Tag ist geschlossen.'});
    expect(v.choices, [Persona.komornik, Persona.nobody]);
    expect(v.say('b', const [('day_closed', {})], now), 'Der Tag ist geschlossen.');
    expect(v.canTease, isFalse);
  });

  test('poškodená pamäť appku nezhodí', () {
    expect((Voice(pack)..restore('{"dog":tr')).hasDog, isFalse);
  });
}
