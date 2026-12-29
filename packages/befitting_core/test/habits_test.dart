import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final noon = DateTime(2026, 5, 2, 12);
  late BefittingDb db;

  setUp(() => db = BefittingDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  FoodDraft food(String name, double amount, {double kcal = 100, bool guess = false, ValueSource? source}) => FoodDraft(
    name: name,
    amount: amount,
    per100: Nutrients(kcal: kcal, protein: 5),
    source: source ?? ValueSource.table,
    min: guess ? amount * 0.8 : null,
    max: guess ? amount * 1.2 : null,
  );

  Future<MealEntry> eat(List<FoodDraft> items, {int day = 0}) async {
    final id = await db.addMeal(noon.add(Duration(days: day)), status: MealStatus.toConfirm);
    for (final d in items) {
      await db.addItem(id, d);
    }
    await db.confirmMeal(id);
    return (await db.mealById(id))!;
  }

  group('čo už bolo zjedené', () {
    test('každá potravina raz, s posledným množstvom, naposledy zjedená prvá', () async {
      await eat([food('Müsli', 80), food('Mlieko', 270)]);
      await eat([food('Müsli', 60)], day: 1);
      await db.addItem(
        await db.addMeal(noon.add(const Duration(days: 2)), status: MealStatus.toConfirm),
        food('Med', 9),
      );
      final (:meals, :foods) = await db.eatenBefore();
      expect(foods.map((i) => (i.name, i.grams)), [('Müsli', 60), ('Mlieko', 270)], reason: 'med nie je potvrdený');
      expect(meals.map((e) => e.items.length), [1, 2]);
      expect(await db.lastPortion('Müsli', FoodUnit.g), 60);
      expect(await db.lastPortion('Med', FoodUnit.g), isNull);
    });

    test('platí opravená hodnota potraviny a zmazaná sa neponúka', () async {
      await db.saveFood(name: 'Jogurt', per100: const Nutrients(kcal: 60), source: ValueSource.database, barcode: '1');
      await eat([
        food('Tvaroh', 200, kcal: 180, source: ValueSource.manual),
        food('Jogurt', 100, kcal: 60, source: ValueSource.database),
      ]);
      final [jogurt, tvaroh] = [...await db.ownFoods()]..sort((a, b) => a.name.compareTo(b.name));
      for (final f in [jogurt, tvaroh]) {
        await db.saveFood(id: f.id, name: f.name, per100: const Nutrients(kcal: 98), source: f.source);
      }
      expect((await db.eatenBefore()).foods.map((i) => i.kcal), [196, 98]);
      await db.trash(db.foods, tvaroh.id, noon);
      expect((await db.eatenBefore()).foods.map((i) => i.name), ['Jogurt']);
    });

    test('vybrané potraviny sa pridajú do jedla ako zadané používateľom', () async {
      final e = await eat([food('Müsli', 80), food('Mlieko', 270)]);
      final id = await db.addMeal(noon, status: MealStatus.toConfirm);
      await db.copyItems((await db.eatenBefore()).foods, id);
      final copy = (await db.mealById(id))!;
      expect(copy.items.map((i) => (i.name, i.grams, i.edited)), [('Müsli', 80, true), ('Mlieko', 270, true)]);
      expect((await db.mealById(e.meal.id))!.items, hasLength(2));
    });
  });

  group('obľúbené jedlá', () {
    test('so známymi gramami sa zapíše potvrdené a zmazanie pôvodného jedla mu neuškodí', () async {
      final e = await eat([food('Vločky', 50), food('Mlieko', 200)]);
      await db.saveFavorite(e, 'Raňajky', noon);
      await db.trash(db.meals, e.meal.id, noon);
      final f = (await db.favoriteMeals()).single;
      expect((f.favorite.name, f.total.kcal, f.exact, f.matches(e)), ('Raňajky', 250, true, true));

      final at = DateTime(2026, 5, 4, 8);
      final (:meal, :confirmed) = await db.eatFavorite(f, at);
      final eaten = (await db.mealById(meal))!;
      expect(confirmed, isTrue);
      expect(
        (eaten.meal.status, eaten.meal.day, eaten.meal.part, eaten.total.kcal),
        (MealStatus.confirmed, '2026-05-04', DayPart.breakfast, 250),
      );
      expect(f.matches(eaten), isTrue);
    });

    test('s odhadom množstva alebo na úpravu čaká na potvrdenie', () async {
      await db.saveFavorite(await eat([food('Ryža', 180, guess: true)]), 'Ryža', noon);
      await db.saveFavorite(await eat([food('Banán', 120)]), 'Banán', noon);
      final [rice, banana] = await db.favoriteMeals();
      final guessed = await db.eatFavorite(rice, noon);
      expect(guessed.confirmed, isFalse);
      expect((await db.mealById(guessed.meal))!.items.single.gramsMin, closeTo(144, 0.01));
      final reviewed = await db.eatFavorite(banana, noon, review: true);
      expect((await db.mealById(reviewed.meal))!.meal.status, MealStatus.toConfirm);
    });

    test('platí opravená hodnota potraviny, zmazaná potravina sa nevráti', () async {
      await db.saveFavorite(await eat([food('Tvaroh', 200, kcal: 180, source: ValueSource.manual)]), 'Tvaroh', noon);
      final f = (await db.ownFoods()).single;
      await db.saveFood(id: f.id, name: f.name, per100: const Nutrients(kcal: 98), source: ValueSource.manual);
      expect((await db.favoriteMeals()).single.total.kcal, 196);
      await db.eatFavorite((await db.favoriteMeals()).single, noon);
      expect((await db.ownFoods()).map((f) => f.kcal), [98]);

      await db.trash(db.foods, f.id, noon);
      expect((await db.favoriteMeals()).single.total.kcal, 360, reason: 'bez potraviny platia vlastné hodnoty');
      await db.eatFavorite((await db.favoriteMeals()).single, noon);
      expect(await db.ownFoods(), isEmpty);
    });

    test('rovnaký názov nahradí obľúbené na jeho mieste, poradie sa dá zmeniť', () async {
      Future<List<String>> names() async => [
        for (final f in await db.favoriteMeals()) '${f.favorite.name} ${f.total.kcal.round()}',
      ];
      await db.saveFavorite(await eat([food('A', 100)]), 'A', noon);
      await db.saveFavorite(await eat([food('B', 100)]), 'B', noon);
      await db.saveFavorite(await eat([food('C', 100)]), 'C', noon);
      await db.favoriteFirst((await db.favoriteMeals()).last.favorite.id);
      expect(await names(), ['C 100', 'A 100', 'B 100']);
      await db.saveFavorite(await eat([food('C', 300)]), 'c', noon);
      expect(await names(), ['c 300', 'A 100', 'B 100']);
      final id = (await db.favoriteMeals()).first.favorite.id;
      await db.renameFavorite(id, 'Cé');
      await db.trash(db.favorites, id, noon);
      expect(await names(), ['A 100', 'B 100']);
      await db.restore(db.favorites, id);
      expect(await names(), ['Cé 300', 'A 100', 'B 100']);
    });

    test('po 30 dňoch v koši zmiznú aj položky', () async {
      await db.saveFavorite(await eat([food('A', 100)]), 'A', noon);
      await db.trash(db.favorites, (await db.favoriteMeals()).single.favorite.id, noon);
      await db.purge(noon.add(const Duration(days: 31)));
      expect(await db.select(db.favoriteItems).get(), isEmpty);
    });

    test('prenesie ich záloha', () async {
      await db.saveFavorite(await eat([food('A', 100)]), 'A', noon);
      final parts = <BackupPart>[];
      await db.dumpParts(parts.add);
      final other = BefittingDb(NativeDatabase.memory());
      await other.loadParts(parts, format: backupFormat, schema: other.schemaVersion);
      expect((await other.favoriteMeals()).single.total.kcal, 100);
      await other.close();
    });
  });

  group('bežná porcia', () {
    test('je medián, kým sa množstvá príliš nelíšia', () {
      expect(usualOf([10, 10]), isNull, reason: 'dve jedlá ešte nie sú zvyk');
      expect(usualOf([60, 50, 55]), 55);
      expect(usualOf([60, 55, 60, 300]), 60);
      expect(usualOf([20, 100, 300, 600]), isNull);
    });

    test('učí sa len z potvrdených množstiev od používateľa, nie z odhadov', () async {
      for (var i = 0; i < 4; i++) {
        await eat([food('Maslo', 10), food('Ryža', 200, guess: true)], day: i);
      }
      final waiting = await db.addMeal(noon, status: MealStatus.toConfirm);
      for (var i = 0; i < 9; i++) {
        await db.addItem(waiting, food('Maslo', 90));
      }
      expect(await db.usualPortions(), [(name: 'Maslo', amount: 10.0, unit: FoodUnit.g)]);
      expect(await db.usualPortion('maslo', FoodUnit.g), 10);
      expect(await db.usualPortion('maslo', FoodUnit.ml), isNull);
    });

    test('nový zvyk vystrieda starý', () async {
      for (var i = 0; i < 30; i++) {
        await eat([food('Chlieb', i < 20 ? 60 : 90)], day: i);
      }
      expect(await db.usualPortion('Chlieb', FoodUnit.g), 90);
    });

    test('AI dostane len porcie potravín zo správy', () async {
      for (var i = 0; i < 3; i++) {
        await eat([food('Maslo', 12), food('Vodka', 40)], day: i);
      }
      Future<String> promptOf(String text) async {
        late String sent;
        final id = await db.addMeal(noon, text: text);
        await db.analyzeMeal(
          id,
          ask: (_, prompt, _) async {
            sent = prompt;
            return '{"items": [{"name": "x", "amount": 100, "amount_source": "user", "per_100": '
                '{"kcal": 1, "protein": 0, "carbs": 0, "fat": 0}}]}';
          },
          readPhoto: (_) => throw UnimplementedError(),
        );
        return sent;
      }

      expect(await promptOf('chlieb s maslom'), contains('USUAL: [{"name":"Maslo","amount":12.0,"unit":"g"}]'));
      expect(await promptOf('chlieb so syrom'), isNot(contains('USUAL')));
    });
  });
}
