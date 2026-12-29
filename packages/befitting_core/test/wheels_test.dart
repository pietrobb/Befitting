import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

/// Hodinový výdaj navyše oproti pokoju v násobkoch pokojového výdaja (MET − 1).
double met(Sport sport, double kmh, {double kg = 70, double slope = 0}) {
  final c = rideCost(sport, [(meters: kmh * 1000, slope: slope, seconds: 3600)]);
  return (kg * c.perKg + c.fixed) / 4184 / kg;
}

/// Jazda na sever po 5 s, tlak podľa sklonu, na konci minúta státia.
Track ride(String sport, double mps, {int seconds = 1800, double slope = 0, bool barometer = true}) {
  final out = ['S;0;1;60', 'A;$sport'];
  for (var s = 0; s <= seconds + 60; s += 5) {
    final m = (s < seconds ? s : seconds) * mps;
    out.add('P;${s * 1000};${10 + m / 111194.93};20.0;5;;${s < seconds ? mps : 0}');
    if (barometer) out.add('B;${s * 1000};${1013.25 - m * slope * 0.12}');
  }
  return Track.parse('x', '${out.join('\n')}\nE;${(seconds + 60) * 1000};WALK;user\n');
}

void main() {
  test('bicykel po rovine: 80 kg, 10 km za pol hodiny', () {
    final c = rideCost(Sport.bike, [(meters: 10000, slope: 0, seconds: 1800)]);
    // Odpor 16,1 N cez reťaz je 165 kJ práce, tá stojí 3,66-krát viac, a k tomu točenie nôh.
    expect((80 * c.perKg + c.fixed) / 4184, closeTo(185, 1));
  });

  test('bicykel je v okolí tabuľky Compendium 2024, ťažšiemu vychádza menej', () {
    for (final (kmh, table) in [(15.1, 5.8), (17.6, 6.8), (20.8, 8.0), (24.1, 10.0), (28.2, 12.0)]) {
      for (final kg in [60.0, 80.0, 100.0]) {
        // Ľahký jazdec vo veľkej rýchlosti je tesne nad ňou: vzduch mu kladie ten istý odpor ako ťažkému.
        expect(met(Sport.bike, kmh, kg: kg) / (table - 1), inInclusiveRange(0.55, 1.1), reason: '$kmh km/h, $kg kg');
      }
    }
  });

  test('ťažší spáli na bicykli viac, ale nie úmerne: odpor vzduchu je ten istý', () {
    final light = met(Sport.bike, 22, kg: 60) * 60, heavy = met(Sport.bike, 22, kg: 120) * 120;
    expect(heavy / light, inInclusiveRange(1.1, 1.7));
  });

  test('kopec rozhoduje: hore stojí viac, dolu bez šliapania nič', () {
    expect(met(Sport.bike, 10, slope: 0.05), greaterThan(2.5 * met(Sport.bike, 10)));
    for (final s in [Sport.bike, Sport.scooter, Sport.skates]) {
      expect(met(s, 10, slope: 0.04), greaterThan(met(s, 10)), reason: s.name);
      expect(met(s, 25, slope: -0.12), 0, reason: s.name);
    }
  });

  test('kolobežka podľa merania Kijima 2007', () {
    for (final (perMinute, table) in [(80, 3.9), (110, 4.3), (140, 5.0)]) {
      expect(met(Sport.scooter, perMinute * 0.06), closeTo(table - 1, 0.15));
    }
    expect(met(Sport.scooter, 30), met(Sport.scooter, 15), reason: 'rýchlejšie sa už len vezie');
  });

  test('korčule podľa tabuľky Compendium 2024', () {
    for (final (kmh, table) in [(14.4, 7.5), (17.7, 9.8), (21.35, 12.3), (24.0, 15.5)]) {
      expect(met(Sport.skates, kmh), closeTo(table - 1, 0.01));
    }
    expect(met(Sport.skates, 16), inInclusiveRange(6.5, 8.8));
    expect(met(Sport.skates, 7.2), closeTo(3.25, 0.01));
  });

  test('iný pohyb závisí len od času', () {
    expect(met(Sport.other, 5), closeTo(3, 0.01));
    expect(met(Sport.other, 30, slope: 0.1), closeTo(3, 0.01));
  });

  group('zaznamenaná jazda', () {
    test('státie nič nestojí a dĺžka úsekov výsledok nemení', () {
      final t = ride('BIKE', 5);
      expect(t.energyKcal(80), closeTo(80 * met(Sport.bike, 18, kg: 80) / 2, 4));
      expect(ride('OTHER', 5).energyKcal(80), closeTo(80 * 3 / 2, 3));
    });

    test('stúpanie z barometra energiu zvýši, bez neho je to rovina', () {
      final flat = ride('BIKE', 4).energyKcal(80);
      expect(ride('BIKE', 4, slope: 0.05).energyKcal(80), greaterThan(2.5 * flat));
      expect(ride('BIKE', 4, slope: 0.05, barometer: false).energyKcal(80), closeTo(flat, 1));
    });

    test('uložené výsledky dajú pre každú váhu to isté', () {
      final t = ride('BIKE', 6, slope: 0.02);
      final saved = Track.saved('x', t.toJson(), () => throw StateError('body netreba'));
      for (final kg in [55.0, 95.0]) {
        expect(saved.energyKcal(kg), closeTo(t.energyKcal(kg), 1e-6));
      }
    });
  });

  test('ručne zapísaná jazda s kopcom', () {
    Track hand({double? up}) => Track.parse(
      'h',
      handTrack(
        start: DateTime(2026, 5, 1, 10),
        duration: const Duration(hours: 1),
        sport: Sport.bike,
        meters: 18000,
        ascentM: up,
      ),
    );
    expect(hand().energyKcal(80), closeTo(80 * met(Sport.bike, 18, kg: 80), 0.5));
    expect(hand(up: 400).energyKcal(80), greaterThan(hand().energyKcal(80) * 1.2));
  });

  test('energia jazdy sa ráta do pohybu dňa', () async {
    final db = BefittingDb(NativeDatabase.memory());
    addTearDown(db.close);
    final t = ride('BIKE', 5);
    expect(await db.saveTrack(t), isNull, reason: 'bez váhy sa nevie');
    await db.setWeight(80, DateTime(1970, 1, 1, 7));
    expect(await db.saveTrack(t), closeTo(t.energyKcal(80), 1e-9));
    expect((await db.walkedByDay(t.day, t.day))[t.day], closeTo(t.energyKcal(80), 1e-9));
  });
}
