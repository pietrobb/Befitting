import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

const perDegree = 111194.93;

/// Chôdza 1,4 m/s po vymyslenej ceste, bod každých 5 s. [at] dostane prejdené metre a vráti východ a sever.
String text(Point<double> Function(double m) at, double meters, {int start = 1000, double noise = 0, int seed = 1}) {
  final r = Random(seed);
  double shake() => (r.nextDouble() - 0.5) * 2 * noise;
  final n = (meters / 7).floor();
  return [
    'S;$start;0;0',
    for (var i = 0; i <= n; i++)
      if (at(i * 7.0) case final p)
        'P;${start + i * 5000};${10 + (p.y + shake()) / perDegree};'
            '${20 + (p.x + shake()) / perDegree / cos(10 * pi / 180)};5;;1.4',
    for (var i = 0; i < n; i++) 'K;${start + i * 5000};9',
    'E;${start + n * 5000};WALK;still',
  ].join('\n');
}

Track walk(Point<double> Function(double m) at, double meters, {double noise = 0, int seed = 1}) =>
    Track.parse('x', text(at, meters, noise: noise, seed: seed));

Point<double> loop(double m) => Point(300 * sin(m / 300), 300 - 300 * cos(m / 300));
Point<double> north(double m) => Point(0, m);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('rovnaká trasa', () {
    final model = RouteShape.of(walk(loop, 1885))!;
    bool same(Track t) => model.sameAs(RouteShape.of(t)!) && RouteShape.of(t)!.sameAs(model);

    test('s chvením GPS, opačným smerom aj s iným začiatkom', () {
      expect(same(walk(loop, 1885, noise: 12, seed: 5)), isTrue);
      expect(same(walk((m) => loop(1885 - m), 1885)), isTrue);
      expect(same(walk((m) => loop(m + 60), 1885)), isTrue);
    });

    test('iná cesta, polovica a posunutá cesta rovnaké nie sú', () {
      expect(same(walk(north, 1885)), isFalse);
      expect(same(walk(loop, 900)), isFalse);
      expect(same(walk((m) => loop(m) + const Point(150, 0), 1885)), isFalse);
      expect(same(walk((m) => loop(m) + const Point(50000, 0), 1885)), isFalse);
    });

    test('uložený tvar sa po prečítaní nezmení', () {
      final again = RouteShape.decode(model.encode())!;
      expect(again.meters, closeTo(model.meters, 5));
      expect(again.sameAs(model), isTrue);
      expect(RouteShape.decode('nezmysel'), isNull);
    });

    test('krátky pohyb sa neporovnáva', () => expect(RouteShape.of(walk(north, 200)), isNull));
  });

  group('orezanie (P9)', () {
    final raw = text(north, 1400); // 200 bodov po 5 s
    test('riadok T odreže začiatok aj koniec a pôvodná trasa zostane', () {
      final t = Track.parse('x', '$raw\nT;101000;801000\n');
      expect((t.startMs, t.endMs), (101000, 801000));
      expect(t.distanceM, closeTo(980, 8));
      expect(t.steps, 141 * 9);
      expect(t.whole!.distanceM, closeTo(1400, 1));
      expect(Track.parse('x', raw).whole, isNull);
    });

    test('platí posledné orezanie, nezmysel sa ignoruje', () {
      expect(Track.parse('x', '$raw\nT;101000;801000\nT;1000;501000').endMs, 501000);
      expect(Track.parse('x', '$raw\nT;900000;100000').whole, isNull);
      expect(Track.parse('x', '$raw\nT;0;99999999').whole, isNull);
    });

    test('orezanie orezanej sa ráta z celej', () {
      final t = Track.parse('x', '$raw\nT;101000;801000\n');
      expect(t.whole!.cut(51000, 901000).distanceM, closeTo(1190, 8));
      expect(t.cut(201000, 801000).whole!.startMs, 1000);
    });

    test('v databáze sa zmení aj čas, kroky a body', () async {
      final db = BefittingDb(NativeDatabase.memory());
      await db.setWeight(80, DateTime(1970));
      await db.saveTrack(Track.parse('x', raw));
      await db.saveTrack(Track.parse('x', '$raw\nT;101000;801000'));
      final a = await db.select(db.activities).getSingle();
      expect((a.at, a.endAt, a.steps), (101000, 801000, 141 * 9));
      expect(a.distanceM, closeTo(980, 8));
      expect(await db.select(db.trackPoints).get(), hasLength(141));
      await db.saveTrack(Track.parse('x', raw));
      expect(await db.select(db.trackPoints).get(), hasLength(201));
      await db.close();
    });
  });

  test('pomenovaná trasa sa dá premenovať a zabudnúť', () async {
    final db = BefittingDb(NativeDatabase.memory());
    await db.nameRoute('Okolo jazera', '10,20 10.01,20');
    final r = (await db.namedRoutes()).single;
    await db.renameRoute(r.id, 'Jazero');
    expect((await db.namedRoutes()).single.name, 'Jazero');
    await db.trash(db.knownRoutes, r.id, DateTime.now());
    expect(await db.namedRoutes(), isEmpty);
    await db.close();
  });
}
