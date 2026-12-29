import 'dart:io';
import 'dart:math';

import 'package:befitting/tracking.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter_test/flutter_test.dart';

final pack = File('assets/voices/komornik.json').readAsStringSync();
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

  test('súbor má jedinečné situácie a rovnaké premenné v oboch jazykoch', () {
    final names = RegExp('"situation": "(.*)"').allMatches(pack).map((m) => m[1]).toList();
    expect(names, hasLength(45));
    expect(names.toSet(), hasLength(45));
    List<String?> vars(String lang) => [
      for (final m in RegExp('"$lang": "(.*)"').allMatches(pack)) RegExp(r'\{\w+\}').stringMatch(m[1]!),
    ];
    expect(vars('sk'), vars('en'));
  });

  test('hláška platí len pri splnenej podmienke', () {
    expect(situations(running, hill), ['hilly_loop', 'elevation_found']);
    expect(situations(running, flat), isEmpty);
    expect(situations(running, walk(morning, endM: 60)), ['elevation_found', 'walk_saved']);
    expect(situations(running, walk(morning, endM: -60)), isEmpty);
    expect(situations(running, walk(morning, topM: 80, endM: -60)), isNot(contains('walk_saved')));
    expect(situations(running, flat, [flat, hill]), ['second_walk']);
    expect(situations(running, hill, [flat, hill]), isNot(contains('second_walk')));
    expect(situations(running, Track.parse('x', 'S;0;1;60\n')), ['walk_start']);
    expect(situations(running, Track.parse('x', 'S;0;0;60\n')), isEmpty);
    expect(situations(running, Track.parse('x', 'S;0;1;60\nE;600000;ASK;user\n')), isEmpty);
    expect(situations(running, null), isEmpty);
  });

  test('„druhá prechádzka dnes“ na druhý deň neplatí', () {
    final cues = cuesFor(running, flat, [flat, hill], now.add(const Duration(days: 1)));
    expect(cues, isEmpty);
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
    var v = Voice(pack);
    final first = v.say('a', cues, now);
    expect(first, startsWith('Čo ide hore'));
    expect(v.say('a', cues, now), first);
    expect(v.say('b', cues, now), startsWith('Satelity'));
    v = Voice(pack)..restore(v.memory);
    expect(v.say('c', cues, now), startsWith('Nanajvýš'));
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
    expect(v.say('a', cues, now), isNull);
    v.hasDog = true;
    expect(v.say('a', cues, now), startsWith('Druhá prechádzka dnes. Pes'));
    expect((Voice(pack)..restore(v.memory)).hasDog, isTrue);
  });

  test('poškodená pamäť appku nezhodí', () {
    expect((Voice(pack)..restore('{"dog":tr')).hasDog, isFalse);
  });
}
