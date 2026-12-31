import 'dart:convert';
import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

/// Desať minút na sever rýchlosťou 1,4 m/s, do polovice 20 m hore a späť dolu.
String walk({int start = 1000000, String? end = 'WALK', double speed = 1.4}) => [
  'S;$start;1;60',
  for (var s = 0; s <= 600; s++) ...[
    'B;${start + s * 1000};${1000 - (s < 300 ? s : 600 - s) * 20 / 300 / 8.3}',
    'K;${start + s * 1000};2',
    if (s % 5 == 0) 'P;${start + s * 1000};${10 + s * speed / 111194.93};20.0;5;;$speed',
  ],
  if (end != null) 'E;${start + 600000};$end;still',
  '',
].join('\n');

void main() {
  late Directory dir;
  late File store;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('befitting');
    store = File('${dir.path}/tracks.json');
    Directory('${dir.path}/tracks').createSync();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  File file(String id) => File('${dir.path}/tracks/$id.track');

  /// Ako po novom spustení appky.
  TrackFiles open() => TrackFiles('${dir.path}/tracks', store);

  /// Zmení obsah tak, že to podľa času ani veľkosti nevidno. Kto súbor číta, dostane nezmysel.
  void spoil(String id) {
    final f = file(id);
    final (time, size) = (f.lastModifiedSync(), f.lengthSync());
    f.writeAsStringSync('x' * size);
    f.setLastModifiedSync(time);
  }

  void same(Track a, Track b) {
    Object? all(Track t) => [
      [t.id, t.startMs, t.endMs, t.manual, t.sport, t.utcOffset, t.kind, t.endReason, t.group, t.byHand],
      [t.steps, t.outside, t.hasRoute, t.hasDistance, t.distanceM, t.effort, t.moving, t.energyKcal(90)],
      [t.climbing?.ascentM, t.climbing?.descentM, t.day],
    ].toString();
    expect(all(a), all(b));
  }

  test('nezmenená trasa sa po spustení nečíta a výsledky sú tie isté', () async {
    // Čas na celé sekundy, presnejší by [spoil] na Macu a Linuxe nevrátil.
    file('a')
      ..writeAsStringSync(walk())
      ..setLastModifiedSync(DateTime(2026));
    final first = (await open().load()).single;
    same(first, Track.parse('a', walk()));
    expect(first.climbing!.ascentM, closeTo(20, 2));
    spoil('a');
    final again = (await open().load()).single;
    same(again, first);
    expect(RouteShape.of(again)!.sameAs(RouteShape.of(Track.parse('a', walk()))!), isTrue);
  });

  test('body sa dočítajú, až keď ich treba', () async {
    file('a').writeAsStringSync('${walk()}T;1100000;1500000\n');
    await open().load();
    final t = (await open().load()).single;
    final fresh = Track.parse('a', '${walk()}T;1100000;1500000\n');
    expect((t.points.length, t.pressures.length, t.stepTimes.length), (81, 401, 802));
    expect(t.path.length, fresh.path.length);
    expect(t.pace.moving, t.moving);
    expect(t.whole!.endMs, 1600000);
    same(t.cut(1200000, 1300000), fresh.cut(1200000, 1300000));
  });

  test('zmenená, pribudnutá aj zmazaná trasa sa spozná', () async {
    file('a').writeAsStringSync(walk());
    file('b').writeAsStringSync(walk(start: 9000000));
    await open().load();
    file('a').writeAsStringSync('${walk()}T;1000000;1300000\n');
    file('b').deleteSync();
    file('c').writeAsStringSync(walk(start: 20000000));
    final found = await open().load();
    expect(found.map((t) => t.id), ['c', 'a']);
    expect(found.last.distanceM, closeTo(420, 10));
    expect((jsonDecode(store.readAsStringSync())['tracks'] as Map).keys, unorderedEquals(['a', 'c']));
  });

  test('po zápise z appky sa trasa prečíta znova, aj keď to na súbore nevidno', () async {
    file('a').writeAsStringSync(walk());
    final files = open();
    await files.load();
    final time = file('a').lastModifiedSync();
    file('a').writeAsStringSync(walk(speed: 1.2));
    file('a').setLastModifiedSync(time);
    files.forget('a');
    expect((await files.load()).single.distanceM, closeTo(720, 5));
  });

  test('bežiaci záznam sa neukladá, ostatné trasy zostanú tie isté objekty', () async {
    file('a').writeAsStringSync(walk());
    file('b').writeAsStringSync(walk(start: 9000000, end: null));
    final files = open();
    final first = await files.load();
    expect(first.first.kind, isNull);
    expect((jsonDecode(store.readAsStringSync())['tracks'] as Map).keys, ['a']);
    file('b').writeAsStringSync(walk(start: 9000000));
    final second = await files.load();
    expect(second.first.kind, TrackKind.walk);
    expect(identical(second.last, first.last), isTrue);
  });

  test('veľa trás naraz, medzi nimi bežiaca a nečitateľná', () async {
    for (var i = 0; i < 60; i++) {
      file('t$i').writeAsStringSync(walk(start: 1000000 * (i + 1)));
    }
    file('zla').writeAsStringSync('V;1\n');
    file('bezi').writeAsStringSync(walk(start: 90000000, end: null));
    final found = await open().load();
    expect(found, hasLength(61));
    expect(found.first.id, 'bezi');
    same(found.last, Track.parse('t0', walk()));
    expect(found.last.points, hasLength(121));
  });

  test('poškodené alebo staršie uložené výsledky sa vypočítajú nanovo', () async {
    file('a').writeAsStringSync(walk());
    await open().load();
    final good = store.readAsStringSync();
    for (final bad in ['', good.substring(0, good.length ~/ 2), good.replaceFirst('"version":', '"version":9')]) {
      store.writeAsStringSync(bad);
      same((await open().load()).single, Track.parse('a', walk()));
      expect(store.readAsStringSync(), good);
    }
  });

  test('zmazaný súbor nezhodí obrazovku, ktorá trasu ešte kreslí', () async {
    file('a').writeAsStringSync(walk());
    await open().load();
    final t = (await open().load()).single;
    file('a').deleteSync();
    expect(t.points, isEmpty);
  });

  test('zmena výpočtov vyžaduje zvýšiť TrackFiles.version', () {
    // Keď tento test padne, uložené výsledky v telefónoch už neplatia: zvýšte verziu a prepíšte čísla.
    final t = Track.parse('a', walk());
    final bike = Track.parse('b', walk().replaceFirst('\n', '\nA;BIKE\n'));
    String n(double? x) => x!.toStringAsFixed(3);
    expect(
      [
        TrackFiles.version,
        n(t.distanceM),
        n(t.effort),
        n(t.energyKcal(90)),
        n(t.climbing?.ascentM),
        t.moving.inSeconds,
      ].followedBy([n(bike.distanceM), n(bike.effort), n(bike.energyKcal(90)), bike.moving.inSeconds]).join(' '),
      '3 840.841 10.000 47.094 18.267 600 840.841 10.000 27.834 600',
    );
  });
}
