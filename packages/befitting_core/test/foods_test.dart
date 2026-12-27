import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final noon = DateTime(2026, 5, 6, 12); // Streda.
  late BefittingDb db;
  setUp(() => db = BefittingDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  FoodDraft draft(String name, double amount, Nutrients per100, {ValueSource source = ValueSource.table}) =>
      FoodDraft(name: name, amount: amount, per100: per100, source: source);

  Future<String> meal(List<FoodDraft> items, {DateTime? at}) async {
    final id = await db.addMeal(at ?? noon, status: MealStatus.toConfirm);
    for (final d in items) {
      await db.addItem(id, d);
    }
    return id;
  }

  group('hrniec (J3)', () {
    // T2: suroviny majú spolu 332 kcal.
    final soup = [
      draft('Zemiaky', 300, const Nutrients(kcal: 77, protein: 2)),
      draft('Mrkva', 200, const Nutrients(kcal: 41)),
      draft('Mlieko', 50, const Nutrients(kcal: 38)),
    ];

    test('T2: z 800 g polievky je porcia 282 g 117 kcal', () async {
      final id = await meal(soup);
      await db.cookMeal(id, name: 'Polievka', cookedGrams: 800, eatenGrams: 282);
      final e = (await db.mealById(id))!;
      expect((e.items.single.name, e.items.single.source), ('Polievka', ValueSource.own));
      expect(e.total.kcal, closeTo(117, 1));
      final r = (await db.recipeEntries()).single;
      expect(r.ingredients.map((i) => (i.food.name, i.item.grams)), [('Zemiaky', 300), ('Mrkva', 200), ('Mlieko', 50)]);
      expect(r.total.kcal, closeTo(332, 0.01));
    });

    test('recept vie AI použiť, suroviny z tabuľky medzi vlastnými nestrašia', () async {
      await db.cookMeal(await meal(soup), name: 'Polievka', cookedGrams: 800, eatenGrams: 282);
      expect(await db.ownFoods(), isEmpty);
      final own = await db.ownList();
      expect((own.single.name, own.single.source), ('Polievka', ValueSource.own));
      expect(own.single.per100.kcal, closeTo(41.5, 0.01));
    });

    test('nové varenie nahradí recept, zapísané jedlo sa nezmení', () async {
      final first = await meal(soup);
      await db.cookMeal(first, name: 'Polievka', cookedGrams: 800, eatenGrams: 282);
      await db.cookMeal(await meal(soup), name: 'Polievka', cookedGrams: 1000, eatenGrams: 100);
      final r = (await db.recipeEntries()).single;
      expect(r.recipe.cookedGrams, 1000);
      await db.setIngredient(r.ingredients.first.item.id, 600);
      expect((await db.recipeById(r.recipe.id))!.total.kcal, closeTo(563, 0.01));
      expect((await db.mealById(first))!.total.kcal, closeTo(117, 1));
      expect(await db.select(db.foods).get(), hasLength(3), reason: 'rovnaká surovina sa nezdvojí');
    });

    test('zmazaná surovina a zmazaný recept zmiznú', () async {
      await db.cookMeal(await meal(soup), name: 'Polievka', cookedGrams: 800, eatenGrams: 282);
      final r = (await db.recipeEntries()).single;
      await db.trash(db.recipeItems, r.ingredients.last.item.id, noon);
      expect((await db.recipeById(r.recipe.id))!.ingredients, hasLength(2));
      await db.trash(db.recipes, r.recipe.id, noon);
      expect(await db.recipeEntries(), isEmpty);
      expect(await db.ownList(), isEmpty);
    });
  });

  group('čiarový kód', () {
    const values = Nutrients(kcal: 65, protein: 12, carbs: 4);

    test('výrobok sa zapamätá aj s balením a druhý zápis ho opraví', () async {
      await db.saveFood(name: 'Tvaroh', per100: values, source: ValueSource.database, barcode: '96385074', pack: 250);
      await db.saveFood(name: 'Tvaroh jemný', per100: values, source: ValueSource.manual, barcode: '96385074');
      final f = (await db.foodByBarcode('96385074'))!;
      expect((f.name, f.pack, f.source), ('Tvaroh jemný', 250, ValueSource.manual));
      expect(await db.ownFoods(), hasLength(1));
      expect(await db.foodByBarcode('3017620422003'), isNull);
    });

    test('hodnoty z databázy nevydávame za vlastné', () async {
      await db.saveFood(name: 'Tvaroh', per100: values, source: ValueSource.database, barcode: '96385074');
      expect((await db.ownList()).single.source, ValueSource.database);
    });

    test('ručne zadané hodnoty nechajú výrobku jeho kód', () async {
      await db.saveFood(name: 'Tvaroh', per100: values, source: ValueSource.manual, barcode: '96385074');
      await db.confirmMeal(await meal([draft('Tvaroh', 200, values, source: ValueSource.manual)]));
      expect((await db.ownFoods()).single.barcode, '96385074');
    });
  });

  group('alkohol (J7)', () {
    test('T3: tri decilitre vína 12,5 % majú 29,6 g alkoholu a 207 kcal', () {
      final wine = drinkPer100(percent: 12.5).portion(300);
      expect(wine.alcohol, closeTo(29.6, 0.05));
      expect(wine.kcal, closeTo(207, 0.5));
      expect(drinkPer100(percent: 12.5, carbsG: 3).portion(300).kcal, closeTo(207 + 36, 0.5));
      expect(drinkPer100(percent: 12.5, carbsG: 3).needsReview, isFalse);
    });

    test('týždenný súčet ráta len potvrdené a nezmazané v rozsahu dní', () async {
      final wine = draft('Víno', 300, drinkPer100(percent: 12.5));
      Future<String> drink(int day, {bool confirm = true}) async {
        final id = await meal([wine], at: DateTime(2026, 5, day, 19));
        if (confirm) await db.confirmMeal(id);
        return id;
      }

      expect(await db.alcoholBetween('2026-05-04', '2026-05-10'), 0);
      await drink(3); // Nedeľa pred týždňom.
      await drink(4);
      await drink(10);
      await drink(6, confirm: false);
      await db.trash(db.meals, await drink(7), noon);
      expect(await db.alcoholBetween('2026-05-04', '2026-05-10'), closeTo(2 * 29.59, 0.05));
    });
  });
}
