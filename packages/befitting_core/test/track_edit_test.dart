import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

/// Rovná chôdza na sever, 1,4 m/s, krok každých 500 ms.
String straight({int seconds = 1200}) => [
  'V;1',
  'S;0;0;60',
  for (var s = 0; s <= seconds; s += 5) ...['P;${s * 1000};${48 + s * 1.4 / 111195};17.0;5.0;;1.4', 'K;${s * 1000};10'],
  'E;${seconds * 1000};WALK;STILL',
  '',
].join('\n');

void main() {
  group('ručný zápis', () {
    final start = DateTime(2026, 12, 27, 10);
    Track hand(Sport sport, int minutes, {double? meters, double? up}) => Track.parse(
      'h',
      handTrack(
        start: start,
        duration: Duration(minutes: minutes),
        sport: sport,
        meters: meters,
        ascentM: up,
      ),
    );

    test('chôdza s kilometrami má čas, energiu aj body', () {
      final t = hand(Sport.walk, 60, meters: 5000);
      expect(t.localStart.hour, 10);
      expect((t.distanceM, t.hasDistance, t.outside, t.steps), (5000, true, false, 0));
      expect(t.pace.moving, const Duration(hours: 1));
      expect(t.pace.standing + t.pace.unmeasured, Duration.zero);
      expect(t.pace.movingMps! * 3.6, closeTo(5, 0.001));
      expect(t.energyKcal(80), closeTo(80 / 4184 * 5000 * 2.5, 0.01));
      expect(t.effort, 60);
      expect(t.climbing, isNull);
    });

    test('beh stojí viac a ráta sa dvojnásobne, kopec pridá', () {
      final run = hand(Sport.walk, 30, meters: 5000);
      expect(run.energyKcal(80), closeTo(80 / 4184 * 5000 * 3.6, 0.01));
      expect(run.effort, 60);
      final hill = hand(Sport.walk, 90, meters: 5000, up: 400);
      expect(hill.energyKcal(80), greaterThan(hand(Sport.walk, 90, meters: 5000).energyKcal(80)));
      expect(hill.climbing!.ascentM, 400);
    });

    test('bez kilometrov zostane čas, bicykel má bod za minútu', () {
      final t = hand(Sport.walk, 40);
      expect((t.hasRoute, t.hasDistance, t.effort), (false, false, 40));
      expect(hand(Sport.bike, 45, meters: 15000).effort, 45);
      final sum = sumOf([t, hand(Sport.bike, 45, meters: 15000), hand(Sport.walk, 60, meters: 5000)]);
      expect((sum.footM, sum.otherM, sum.moving.inMinutes), (5000, 15000, 145));
    });

    test('činnosť z opisu má energiu podľa náročnosti aj bez kilometrov', () async {
      Track snow(double met) => Track.parse(
        'h',
        handTrack(
          start: start,
          duration: const Duration(minutes: 30),
          sport: Sport.other,
          described: (name: 'sneh;\n pred domom', met: met),
        ),
      );
      final t = snow(6);
      expect(t.described, (name: 'sneh pred domom', met: 6.0));
      expect((t.hasRoute, t.hasDistance, t.hasEnergy, t.distanceM), (false, false, true, 0));
      expect(t.energyKcal(80), closeTo(80 * 5 * 0.5, 0.01), reason: 'bez pokojového výdaja');
      expect([snow(2.9).effort, snow(3).effort, t.effort], [0, 30, 60]);
      final saved = Track.saved('h', t.toJson(), () => t);
      expect((saved.described, saved.energyKcal(80), saved.effort), (t.described, t.energyKcal(80), t.effort));

      final db = BefittingDb(NativeDatabase.memory());
      await db.setWeight(80, start);
      expect(await db.saveTrack(t), closeTo(200, 0.01));
      expect((await db.walkedByDay(t.day, t.day))[t.day], closeTo(200, 0.01));
      await db.close();
    });

    test('v databáze sa oprava prejaví a nezdvojí', () async {
      final db = BefittingDb(NativeDatabase.memory());
      await db.setWeight(80, start);
      expect(await db.saveTrack(hand(Sport.walk, 60, meters: 5000)), isNotNull);
      expect(await db.saveTrack(hand(Sport.bike, 60)), isNull);
      final a = (await db.select(db.activities).get()).single;
      expect((a.kind, a.distanceM, a.energyKcal, a.heightMethod), (ActivityKind.bike, null, null, null));
      await db.close();
    });
  });

  group('rozdelenie', () {
    final text = straight();
    final all = Track.parse('a', text);

    test('časti spolu dajú celok a dajú sa spojiť', () {
      final (one, two) = splitTrack(text, all, 480000);
      final (a, b) = (Track.parse('a', one), Track.parse('b', two));
      expect((a.startMs, a.endMs, b.startMs, b.endMs), (0, 480000, 480000, 1200000));
      expect(a.distanceM + b.distanceM, closeTo(all.distanceM, 1));
      expect((a.group, b.group, a.whole, b.whole), ('a', 'a', null, null));
      final again = Track.parse('b', joinTrack(two, [b])); // Prvú časť medzitým niekto zmazal.
      expect((again.startMs, again.endMs, again.group), (0, 1200000, null));
    });

    test('orezanie spred rozdelenia spojenie prežije', () {
      const cut = 'T;0;900000\n';
      final (one, two) = splitTrack('$text$cut', Track.parse('a', '$text$cut'), 480000);
      final (a, b) = (Track.parse('a', one), Track.parse('b', two));
      final again = Track.parse('a', joinTrack(one, [a, b]));
      expect((again.startMs, again.endMs, again.whole!.endMs), (0, 900000, 1200000));
    });

    test('časť sa dá orezať aj znova rozdeliť, orezanie zostane', () {
      final (_, two) = splitTrack(text, all, 480000);
      final trimmed = Track.parse('b', '${two}T;600000;1100000\n');
      expect((trimmed.startMs, trimmed.whole!.startMs, trimmed.whole!.endMs), (600000, 480000, 1200000));
      final (c, d) = splitTrack('${two}T;600000;1100000\n', trimmed, 900000);
      final (e, f) = (Track.parse('b', c), Track.parse('d', d));
      expect((e.startMs, e.endMs, e.whole!.startMs, e.group), (600000, 900000, 480000, 'a'));
      expect((f.startMs, f.endMs, f.whole!.endMs, f.group), (900000, 1100000, 1200000, 'a'));
    });
  });
}
