import 'package:drift/drift.dart';

import '../meal_ai.dart';
import '../nutrition.dart';
import 'database.dart';
import 'meals.dart';
import 'tables.dart';

extension FoodValues on Food {
  Nutrients get per100 =>
      Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat, fiber: fiber, alcohol: alcohol, salt: salt);
}

/// Surovina receptu, množstvo je v jednotke potraviny.
class Ingredient {
  const Ingredient(this.item, this.food);

  final RecipeItem item;
  final Food food;

  Nutrients get total => food.per100.portion(item.grams);
}

class RecipeEntry {
  const RecipeEntry(this.recipe, this.ingredients);

  final Recipe recipe;
  final List<Ingredient> ingredients;

  Nutrients get total => ingredients.fold(const Nutrients(salt: 0), (s, i) => s + i.total);
  Nutrients get per100 => total.portion(100, of: recipe.cookedGrams);
}

/// Hodnoty potraviny sedia s [v] až na zaokrúhlenie.
bool _same(Food f, Nutrients v) {
  bool near(double a, double b) => (a - b).abs() <= 0.005 * b + 0.05;
  return near(f.kcal, v.kcal) && near(f.protein, v.protein) && near(f.carbs, v.carbs) && near(f.fat, v.fat);
}

/// Surovina z tabuľky alebo od AI sa medzi vlastnými potravinami neukazuje, patrí len receptu.
const _hidden = [ValueSource.table, ValueSource.aiEstimate];

extension FoodsDb on BefittingDb {
  SimpleSelectStatement<$FoodsTable, Food> get _own =>
      select(foods)..where((f) => f.deletedAt.isNull() & f.source.isNotInValues(_hidden));

  Future<List<Food>> ownFoods() =>
      (_own
            ..orderBy([(f) => OrderingTerm.desc(f.rowId)])
            ..limit(200))
          .get();

  /// Vlastné potraviny a recepty pre AI. Recept má prednosť pred potravinou s rovnakým názvom, novšia pred staršou.
  Future<List<OwnFood>> ownList() async {
    final cooked = await recipeEntries();
    final names = {for (final r in cooked) r.recipe.name};
    return [
      for (final r in cooked) (name: r.recipe.name, per100: r.per100, source: ValueSource.own),
      for (final f in await ownFoods())
        if (names.add(f.name))
          (
            name: f.name,
            per100: f.per100,
            source: f.source == ValueSource.database ? ValueSource.database : ValueSource.own,
          ),
    ];
  }

  Future<Food?> foodByBarcode(String code) =>
      (_own
            ..where((f) => f.barcode.equals(code))
            ..limit(1))
          .getSingleOrNull();

  /// Uloží potravinu, tú istú (podľa [id] alebo kódu) prepíše.
  ///
  /// Bez [id] a kódu sa nič neprepisuje: rovnaký názov môže mať iný výrobok alebo hodnoty, ktoré používateľ opravil.
  /// Ak už rovnaká potravina s rovnakými hodnotami existuje, vráti ju.
  Future<Food> saveFood({
    required String name,
    required Nutrients per100,
    required ValueSource source,
    FoodUnit unit = FoodUnit.g,
    FoodState state = FoodState.asEaten,
    String? id,
    String? barcode,
    String? brand,
    double? pack,
    FoodGroup? group,
  }) => transaction(() async {
    if (id == null && barcode == null) {
      final named = await (_own..where((f) => f.name.equals(name) & f.unit.equalsValue(unit))).get();
      if (named.where((f) => _same(f, per100)).firstOrNull case final f?) {
        if (f.salt != null || per100.salt == null) return f;
        await (update(foods)..where((o) => o.id.equals(f.id))).write(FoodsCompanion(salt: Value(per100.salt)));
        return f.copyWith(salt: Value(per100.salt));
      }
    }
    final known = id != null
        ? await (_own..where((f) => f.id.equals(id))).getSingleOrNull()
        : barcode == null
        ? null
        : await foodByBarcode(barcode);
    final values = FoodsCompanion(
      name: Value(name),
      kcal: Value(per100.kcal),
      protein: Value(per100.protein),
      carbs: Value(per100.carbs),
      fat: Value(per100.fat),
      fiber: Value(per100.fiber),
      alcohol: Value(per100.alcohol),
      salt: id == null ? Value.absentIfNull(per100.salt) : Value(per100.salt),
      unit: Value(unit),
      state: Value(state),
      source: Value(source),
      barcode: barcode == null ? const Value.absent() : Value(barcode),
      brand: brand == null ? const Value.absent() : Value(brand),
      pack: pack == null ? const Value.absent() : Value(pack),
      foodGroup: Value.absentIfNull(group),
    );
    if (known == null) return into(foods).insertReturning(values);
    await (update(foods)..where((f) => f.id.equals(known.id))).write(values);
    return (select(foods)..where((f) => f.id.equals(known.id))).getSingle();
  });

  Future<List<RecipeEntry>> recipeEntries() async {
    final all =
        await (select(recipes)
              ..where((r) => r.deletedAt.isNull())
              ..orderBy([(r) => OrderingTerm.desc(r.rowId)]))
            .get();
    final parts =
        await (select(recipeItems).join([innerJoin(foods, foods.id.equalsExp(recipeItems.food))])
              ..where(recipeItems.deletedAt.isNull() & recipeItems.recipe.isIn([for (final r in all) r.id]))
              ..orderBy([OrderingTerm.asc(recipeItems.rowId)]))
            .get();
    return [
      for (final r in all)
        RecipeEntry(r, [
          for (final p in parts)
            if (p.readTable(recipeItems).recipe == r.id) Ingredient(p.readTable(recipeItems), p.readTable(foods)),
        ]),
    ];
  }

  Future<RecipeEntry?> recipeById(String id) async =>
      (await recipeEntries()).where((r) => r.recipe.id == id).firstOrNull;

  Future<void> saveRecipe(Recipe r) => update(recipes).replace(r);

  Future<void> addIngredient(String recipe, FoodDraft d) => transaction(() async {
    final same = await (select(
      foods,
    )..where((f) => f.name.equals(d.name) & f.unit.equalsValue(d.unit) & f.deletedAt.isNull())).get();
    final v = d.per100;
    final food =
        same.where((f) => _same(f, v)).firstOrNull ??
        await into(foods).insertReturning(
          FoodsCompanion.insert(
            name: d.name,
            kcal: v.kcal,
            protein: v.protein,
            carbs: v.carbs,
            fat: v.fat,
            fiber: Value(v.fiber),
            alcohol: Value(v.alcohol),
            salt: Value(v.salt),
            unit: Value(d.unit),
            state: Value(d.state),
            source: d.source,
            foodGroup: Value(d.group),
          ),
        );
    await into(recipeItems).insert(RecipeItemsCompanion.insert(recipe: recipe, food: food.id, grams: d.amount));
  });

  Future<void> setIngredient(String id, double amount) =>
      (update(recipeItems)..where((i) => i.id.equals(id))).write(RecipeItemsCompanion(grams: Value(amount)));

  /// Z položiek jedla spraví recept a v jedle nechá zjedenú porciu (J3).
  /// Recept s rovnakým názvom nahradí: tá istá polievka vyjde zakaždým trochu inak.
  Future<void> cookMeal(String meal, {required String name, required double cookedGrams, required double eatenGrams}) =>
      transaction(() async {
        final now = DateTime.now();
        final items = (await mealById(meal))!.items;
        final old = await (select(recipes)..where((r) => r.name.equals(name) & r.deletedAt.isNull())).get();
        final r = await into(recipes).insertReturning(RecipesCompanion.insert(name: name, cookedGrams: cookedGrams));
        for (final i in items) {
          await addIngredient(
            r.id,
            FoodDraft(
              name: i.name,
              amount: i.grams,
              unit: i.unit,
              state: i.state,
              per100: i.nutrients.portion(100, of: i.grams),
              source: i.source,
              group: i.foodGroup,
            ),
          );
          await removeItem(i.id, now);
        }
        for (final o in old) {
          await trash(recipes, o.id, now);
        }
        await addItem(
          meal,
          FoodDraft(
            name: name,
            amount: eatenGrams,
            state: FoodState.cooked,
            per100: (await recipeById(r.id))!.per100,
            source: ValueSource.own,
          ),
        );
      });
}
