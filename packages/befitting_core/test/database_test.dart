import 'dart:convert';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

final now = DateTime.utc(2026, 5, 1, 12);

void main() {
  late BefittingDb db;

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() => db = BefittingDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<Meal> meal() => db
      .into(db.meals)
      .insertReturning(
        MealsCompanion.insert(
          at: now.millisecondsSinceEpoch,
          utcOffsetMin: 60,
          day: '2026-05-01',
          part: DayPart.lunch,
          status: MealStatus.confirmed,
        ),
      );

  Future<MealItem> item(String meal, {double grams = 10}) => db
      .into(db.mealItems)
      .insertReturning(
        MealItemsCompanion.insert(
          meal: meal,
          name: 'olivový olej',
          grams: grams,
          kcal: 88.4,
          protein: 0,
          carbs: 0,
          fat: 10,
          source: ValueSource.table,
        ),
      );

  Future<Food> food(String name) => db
      .into(db.foods)
      .insertReturning(
        FoodsCompanion.insert(name: name, kcal: 100, protein: 1, carbs: 2, fat: 3, source: ValueSource.own),
      );

  test('kľúče sú platné UUID a neopakujú sa', () {
    final ids = {for (var i = 0; i < 1000; i++) newId()};
    expect(ids, hasLength(1000));
    expect(ids, everyElement(matches(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
  });

  test('kroky skončených dní sa opakovaním nezdvoja', () async {
    await db.saveSteps({'2026-04-29': 5000, '2026-04-30': 700});
    await db.saveSteps({'2026-04-29': 5000, '2026-04-30': 720});
    final rows = await db.select(db.stepDays).get();
    expect({for (final r in rows) r.day: r.steps}, {'2026-04-29': 5000, '2026-04-30': 720});
    expect(await db.select(db.changeLogs).get(), hasLength(1));
  });

  group('história zmien', () {
    test('oprava položky nechá pôvodné hodnoty', () async {
      final i = await item((await meal()).id);
      await db.update(db.mealItems).replace(i.copyWith(grams: 25, name: 'olej "extra"'));
      await db.update(db.mealItems).replace(i.copyWith(grams: 30));
      final log = await db.select(db.changeLogs).get();
      expect(log.map((l) => (l.changedTable, l.record)), everyElement(('meal_items', i.id)));
      expect(log.map((l) => jsonDecode(l.oldValue)['grams']), [10, 25]);
      expect(jsonDecode(log.last.oldValue)['name'], 'olej "extra"');
      expect(log.last.at, closeTo(DateTime.now().millisecondsSinceEpoch, 60000));
    });

    test('zápis tých istých hodnôt históriu nezapĺňa', () async {
      final i = await item((await meal()).id);
      await db.update(db.mealItems).replace(i);
      expect(await db.select(db.changeLogs).get(), isEmpty);
    });

    test('zmena uzavretia dňa sa zapíše', () async {
      await db.into(db.days).insert(DaysCompanion.insert(day: '2026-05-01'));
      await db.update(db.days).write(const DaysCompanion(closed: Value(true)));
      final log = await db.select(db.changeLogs).getSingle();
      expect((log.changedTable, log.record, jsonDecode(log.oldValue)['closed']), ('days', '2026-05-01', 0));
    });
  });

  group('kôš', () {
    test('záznam sa dá obnoviť a do 30 dní nezmizne', () async {
      final m = await meal();
      await db.trash(db.meals, m.id, now);
      expect((await db.select(db.meals).getSingle()).deletedAt, now.millisecondsSinceEpoch);
      await db.purge(now.add(const Duration(days: 29)));
      await db.restore(db.meals, m.id);
      expect((await db.select(db.meals).getSingle()).deletedAt, isNull);
    });

    test('po 30 dňoch zmizne aj s položkami, fotkou a históriou', () async {
      final gone = await meal();
      final kept = await meal();
      for (final m in [gone, kept]) {
        final i = await item(m.id);
        await db.update(db.mealItems).replace(i.copyWith(grams: 20));
        await db.into(db.photos).insert(PhotosCompanion.insert(meal: m.id, path: '${m.id}.jpg', kind: PhotoKind.plate));
      }
      await db.trash(db.meals, gone.id, now);
      expect(await db.purge(now.add(const Duration(days: 30))), ['${gone.id}.jpg']);
      expect((await db.select(db.meals).getSingle()).id, kept.id);
      expect((await db.select(db.mealItems).getSingle()).meal, kept.id);
      expect(await db.select(db.photos).get(), hasLength(1));
      expect((await db.select(db.changeLogs).getSingle()).changedTable, 'meal_items');
    });

    test('zmazaná potravina zostane, kým je v recepte', () async {
      final used = await food('mrkva');
      final unused = await food('kel');
      final r = await db.into(db.recipes).insertReturning(RecipesCompanion.insert(name: 'polievka', cookedGrams: 800));
      await db.into(db.recipeItems).insert(RecipeItemsCompanion.insert(recipe: r.id, food: used.id, grams: 200));
      await db.trash(db.foods, used.id, now);
      await db.trash(db.foods, unused.id, now);
      final later = now.add(const Duration(days: 40));
      await db.purge(later);
      expect((await db.select(db.foods).getSingle()).id, used.id);
      await db.trash(db.recipes, r.id, now);
      await db.purge(later);
      expect(await db.select(db.foods).get(), isEmpty);
    });
  });

  test('položka nemôže patriť neexistujúcemu jedlu', () async {
    await expectLater(item('nič'), throwsA(isA<SqliteException>()));
  });

  group('váha', () {
    Future<double?> at(DateTime t) => db.weightAt(t.millisecondsSinceEpoch);

    test('platí posledná dovtedy zapísaná, pred prvou prvá', () async {
      expect(await at(DateTime(2026, 5, 1)), isNull);
      await db.setWeight(99, DateTime(2026, 5, 1, 7));
      await db.setWeight(97, DateTime(2026, 5, 8, 7));
      expect(await at(DateTime(2026, 4, 1)), 99);
      expect(await at(DateTime(2026, 5, 5)), 99);
      expect(await at(DateTime(2026, 5, 9)), 97);
    });

    test('druhý zápis v ten istý deň je oprava, po štvrtej ráno nový deň', () async {
      await db.setWeight(89, DateTime(2026, 5, 1, 7));
      await db.setWeight(98, DateTime(2026, 5, 2, 3));
      await db.setWeight(97, DateTime(2026, 5, 2, 7));
      final all = await db.select(db.bodyMeasures).get();
      expect(all.map((m) => (m.day, m.value)), [('2026-05-01', 98), ('2026-05-02', 97)]);
      expect(jsonDecode((await db.select(db.changeLogs).getSingle()).oldValue)['value'], 89);
    });

    test('zmazané meranie sa neráta', () async {
      await db.setWeight(99, DateTime(2026, 5, 1, 7));
      await db.trash(db.bodyMeasures, (await db.select(db.bodyMeasures).getSingle()).id, now);
      expect(await at(DateTime(2026, 5, 2)), isNull);
    });
  });

  group('uloženie trasy', () {
    Track track(String kind, {String id = 'a'}) {
      const t = 1777604400000; // 1. 5. 2026 o 3:00 UTC, teda 5:00 miestneho času
      return Track.parse(
        id,
        [
          'S;$t;0;120',
          for (var i = 0; i <= 100; i++) 'P;${t + i * 10000};${45 + i * 0.00015};10;5;0;0',
          for (var s = 0; s <= 1000; s++) 'B;${t + s * 1000};${950 - s * 0.005}',
          'K;${t + 5000};1300',
          if (kind.isNotEmpty) 'E;${t + 1000000};$kind;test',
        ].join('\n'),
      );
    }

    test('prechádzka má dĺžku, stúpanie, energiu aj body', () async {
      final t = track('WALK');
      await db.setWeight(100, DateTime(2026, 4, 1, 7));
      await db.saveTrack(t);
      final a = await db.select(db.activities).getSingle();
      expect((a.day, a.kind, a.steps, a.heightMethod), ('2026-05-01', ActivityKind.walk, 1300, HeightMethod.barometer));
      expect(a.distanceM, closeTo(t.distanceM, 1e-9));
      expect(a.ascentM, closeTo(44, 3));
      expect(a.energyKcal, closeTo(t.energyKcal(100), 1e-9));
      final points = await db.select(db.trackPoints).get();
      expect(points, hasLength(101));
      expect(points.last.heightM, closeTo(44, 2));
      expect(points.last.pressureHpa, closeTo(945, 0.01));
    });

    test('opakované uloženie nezdvojí, len prepočíta energiu podľa váhy', () async {
      final t = track('WALK');
      expect(await db.saveTrack(t), isNull);
      for (final kg in [89.0, 98.0]) {
        await db.setWeight(kg, DateTime(2026, 6, 1, 7));
        expect(await db.saveTrack(t), t.energyKcal(kg));
        expect((await db.select(db.activities).getSingle()).energyKcal, t.energyKcal(kg));
      }
      await db.setWeight(50, DateTime(2026, 7, 1, 7));
      expect(await db.saveTrack(t), t.energyKcal(98));
    });

    test('stúpanie uložené starým výpočtom sa opraví aj pri bodoch', () async {
      final t = track('WALK');
      await db.saveTrack(t);
      await db.update(db.activities).write(const ActivitiesCompanion(ascentM: Value(118)));
      await db.update(db.trackPoints).write(const TrackPointsCompanion(heightM: Value(118)));
      await db.saveTrack(t);
      expect((await db.select(db.activities).getSingle()).ascentM, t.climbing!.ascentM);
      final points = await db.select(db.trackPoints).get();
      expect(points, hasLength(101));
      expect(points.last.heightM, closeTo(44, 2));
    });

    test('dĺžka uložená starým výpočtom sa opraví', () async {
      final t = track('WALK');
      await db.saveTrack(t);
      await db.update(db.activities).write(const ActivitiesCompanion(distanceM: Value(1)));
      await db.saveTrack(t);
      expect((await db.select(db.activities).getSingle()).distanceM, t.distanceM);
    });

    test('viac trás naraz sa uloží rovnako ako po jednej', () async {
      await db.setWeight(100, DateTime(2026, 4, 1, 7));
      final (a, b, c) = (track('WALK'), track('INDOOR', id: 'b'), track('ASK', id: 'c'));
      final energy = await db.saveTracks([a, b, c]);
      expect([energy[a], energy[b], energy[c]], [a.energyKcal(100), null, c.energyKcal(100)]);
      expect(await db.saveTracks([a, b, c]), energy);
      expect((await db.select(db.activities).get()).map((x) => x.origin), unorderedEquals(['track:a', 'track:b']));
    });

    test('zmazaná trasa sa zo súboru nevráti', () async {
      await db.saveTrack(track('WALK'));
      await db.trashTrack('a', now);
      await db.saveTrack(track('WALK'));
      expect((await db.select(db.activities).getSingle()).deletedAt, isNotNull);
    });

    test('pohyb doma má len čas a kroky', () async {
      await db.saveTrack(track('INDOOR'));
      final a = await db.select(db.activities).getSingle();
      expect((a.kind, a.steps), (ActivityKind.indoor, 1300));
      expect([a.distanceM, a.ascentM, a.energyKcal], everyElement(isNull));
      expect(await db.select(db.trackPoints).get(), isEmpty);
    });

    test('pohyb bez GPS sa nevydáva za pohyb doma', () async {
      await db.saveTrack(track('UNPLACED'));
      final a = await db.select(db.activities).getSingle();
      expect((a.kind, a.steps, a.distanceM, a.energyKcal), (ActivityKind.unplaced, 1300, null, null));
    });

    test('bicykel má dĺžku aj vlastnú energiu, nie energiu chôdze', () async {
      const t = 1777604400000;
      final ride = Track.parse(
        'b',
        [
          'S;$t;1;120',
          'A;BIKE',
          for (var i = 0; i <= 60; i++) 'P;${t + i * 5000};${10 + i * 0.0006};20.0;5;;', // asi 13 m/s
          'E;${t + 300000};WALK;user',
        ].join('\n'),
      );
      expect(ride.sport, Sport.bike);
      expect(ride.path, hasLength(61));
      await db.setWeight(100, DateTime(2026, 4, 1, 7));
      expect(await db.saveTrack(ride), ride.energyKcal(100));
      final a = await db.select(db.activities).getSingle();
      expect((a.kind, a.energyKcal), (ActivityKind.bike, ride.energyKcal(100)));
      expect(a.energyKcal, isNot(closeTo(onFootKcal(100, ride.segments), 20)));
      expect(a.distanceM, closeTo(4003, 5));
    });

    test('bežiaca a nerozhodnutá trasa sa neuloží', () async {
      await db.saveTrack(track(''));
      await db.saveTrack(track('ASK'));
      expect(await db.select(db.activities).get(), isEmpty);
    });
  });
}
