import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart' hide TrackPoint;
import 'package:drift/native.dart';
import 'package:test/test.dart';

/// Chôdza na sever 1,4 m/s, bod každých 5 s.
String north({int seconds = 1200, bool pressure = false, String after = ''}) => [
  'V;1',
  'S;0;0;60',
  for (var s = 0; s <= seconds; s += 5) ...[
    'P;${s * 1000};${48 + s * 1.4 / 111195};17.0;5.0;;1.4',
    if (pressure) 'B;${s * 1000};980.0',
  ],
  'E;${seconds * 1000};WALK;still',
  '$after\n',
].join('\n');

/// Svah, ktorý na jednom bode modelu stúpne o [perPixel] metrov smerom na sever.
double Function(TerrainTile, int, int) slope(double perPixel) =>
    (tile, x, y) => 5000 - perPixel * ((tile.y - 1400) * 256 + y);

void main() {
  List<HeightSample> heights(String text, [double perPixel = 2]) =>
      terrainAlong(Track.parse('a', text).path, slope(perPixel));

  test('dlaždica podľa mapy sveta', () {
    // Vypočítané podľa vzorca OpenStreetMap pre Bratislavu.
    const p = TrackPoint(0, 48.1486, 17.1077, 5);
    expect(terrainTiles([p]), {(x: 2242, y: 1421)});
  });

  test('stúpanie, klesanie, dĺžka aj energia sa rátajú z terénu a sú označené', () {
    final flat = Track.parse('a', north());
    expect((flat.climbing, flat.fromTerrain, flat.heights), (null, false, null));

    final t = Track.parse('a', withTerrain(north(), heights(north())));
    // 1 680 m na sever, bod modelu má na tejto šírke 25,6 m.
    expect(t.climbing!.ascentM, closeTo(1680 / 25.6 * 2, 8));
    expect(t.climbing!.descentM, 0);
    expect(t.fromTerrain, isTrue);
    expect(t.heights!.first, 0);
    expect(t.heightTimes, hasLength(t.heights!.length));
    expect(t.distanceM, greaterThan(flat.distanceM));
    expect(t.energyKcal(80), greaterThan(flat.energyKcal(80)));
    expect(splitsOf(t).first.riseM, closeTo(1000 / 25.6 * 2, 6));
  });

  test('barometer má prednosť', () {
    final t = Track.parse('a', withTerrain(north(pressure: true), heights(north())));
    expect((t.fromTerrain, t.climbing!.ascentM), (false, 0));
  });

  test('drobné nerovnosti modelu na rovine nevyrobia kopce', () {
    final path = Track.parse('a', north()).path;
    final t = Track.parse('a', withTerrain(north(), terrainAlong(path, (tile, x, y) => 200 + (y.isEven ? 4 : -4))));
    expect(t.climbing!.ascentM, 0);
  });

  test('koniec záznamu zostane na konci súboru a opakovanie nič nezdvojí', () {
    final once = withTerrain(north(after: 'T;0;600000'), heights(north()));
    expect(once.trimRight().split('\n').reversed.take(2), ['T;0;600000', 'E;1200000;WALK;still']);
    expect(withTerrain(once, heights(north())), once);
    expect(withoutTerrain(once), north(after: 'T;0;600000'));
  });

  test('orezanie nechá len výšky zvyšnej časti, spojenie ich zahodí', () {
    final text = withTerrain(north(), heights(north()));
    final all = Track.parse('a', text);
    final half = all.cut(600000, 1200000);
    expect(half.heights!.first, 0);
    expect(half.climbing!.ascentM, closeTo(all.climbing!.ascentM / 2, 6));

    final (one, two) = splitTrack(text, all, 600000);
    final (a, b) = (Track.parse('a', one), Track.parse('b', two));
    expect(a.climbing!.ascentM + b.climbing!.ascentM, closeTo(all.climbing!.ascentM, 6));
    expect(Track.parse('a', joinTrack(one, [a, b])).climbing, isNull);
  });

  test('uložené výsledky aj databáza vedia, že výšky sú z terénu', () async {
    final t = Track.parse('a', withTerrain(north(), heights(north())));
    final saved = Track.saved('a', t.toJson(), () => fail('body netreba'));
    expect((saved.fromTerrain, saved.climbing!.ascentM), (true, t.climbing!.ascentM));

    final db = BefittingDb(NativeDatabase.memory());
    await db.saveTrack(Track.parse('a', north()));
    expect((await db.select(db.activities).get()).single.heightMethod, isNull);
    await db.saveTrack(t);
    final a = (await db.select(db.activities).get()).single;
    expect((a.heightMethod, a.ascentM), (HeightMethod.terrain, t.climbing!.ascentM));
    await db.close();
  });
}
