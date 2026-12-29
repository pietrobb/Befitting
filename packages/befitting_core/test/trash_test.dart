import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  final noon = DateTime(2026, 5, 2, 12);
  late BefittingDb db;
  setUp(() => db = BefittingDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<String> eat(String? name) async {
    final id = await db.addMeal(noon, status: MealStatus.toConfirm);
    if (name != null) {
      await db.addItem(
        id,
        FoodDraft(name: name, amount: 100, per100: const Nutrients(kcal: 50), source: ValueSource.manual),
      );
      await db.confirmMeal(id);
    }
    return id;
  }

  DateTime later(int hours) => noon.add(Duration(hours: hours));

  test('kôš ukáže všetko zmazané od najnovšieho a vráti to', () async {
    final meal = await eat('Tvaroh');
    final food = (await db.ownFoods()).single;
    await db.saveFavorite((await db.mealById(meal))!, 'Raňajky', noon);
    final favorite = (await db.favoriteMeals()).single.favorite;
    final recipe = await db.into(db.recipes).insertReturning(RecipesCompanion.insert(name: 'Guláš', cookedGrams: 900));
    await db.setWeight(98.4, noon);
    final weight = (await db.measures(MeasureKind.weight)).single;
    await db.trash(db.meals, meal, later(1));
    await db.trash(db.foods, food.id, later(2));
    await db.trash(db.favorites, favorite.id, later(3));
    await db.trash(db.recipes, recipe.id, later(4));
    await db.trash(db.bodyMeasures, weight.id, later(5));
    await db.trash(db.meals, await eat(null), later(6)); // prázdne jedlo zahodila appka

    final all = await db.trashed();
    expect(
      [
        for (final t in all)
          switch (t.record) {
            final MealEntry e => e.title,
            final BodyMeasure m => '${m.value}',
            final Food f => f.name,
            final Recipe r => r.name,
            final Favorite f => f.name,
            _ => '?',
          },
      ],
      ['98.4', 'Guláš', 'Raňajky', 'Tvaroh', 'Tvaroh'],
    );
    expect(all.last.at, later(1));
    for (final t in all) {
      await db.restoreTrashed(t.record, later(7));
    }
    expect(await db.trashed(), isEmpty);
    expect((await db.mealById(meal))!.total.kcal, 50);
    expect(await db.ownFoods(), hasLength(1));
    expect(await db.favoriteMeals(), hasLength(1));
    expect(await db.recipeEntries(), hasLength(1));
    expect((await db.measures(MeasureKind.weight)).single.value, 98.4);
  });

  test('čo zmazaný záznam medzitým nahradilo, ide do koša namiesto neho', () async {
    await db.setWeight(98.4, noon);
    await db.trash(db.bodyMeasures, (await db.measures(MeasureKind.weight)).single.id, noon);
    await db.setWeight(89.4, noon);
    await db.restoreTrashed((await db.trashed()).single.record, later(1));
    expect((await db.measures(MeasureKind.weight)).single.value, 98.4);
    expect(((await db.trashed()).single.record as BodyMeasure).value, 89.4);

    Future<Food> scan(double kcal) => db.saveFood(
      name: 'Jogurt',
      per100: Nutrients(kcal: kcal),
      source: ValueSource.database,
      barcode: '96385074',
    );
    final old = await scan(60);
    await db.trash(db.foods, old.id, noon);
    await scan(70);
    await db.restoreTrashed(old, later(1));
    expect((await db.ownFoods()).single.kcal, 60);
  });
}
