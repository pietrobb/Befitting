import 'package:drift/drift.dart';

import '../food_groups.dart';
import '../nutrition.dart';
import 'database.dart';
import 'foods.dart';
import 'meals.dart';
import 'tables.dart';

/// Obľúbené jedlo so svojimi položkami.
class FavoriteEntry {
  const FavoriteEntry(this.favorite, this.items);

  final Favorite favorite;
  final List<FavoriteItem> items;

  Nutrients get total => items.fold(const Nutrients(), (s, i) => s + i.nutrients);

  /// Všetky množstvá sú známe, jedlo sa zapíše bez potvrdzovania.
  bool get exact => items.every((i) => i.gramsMin == null);

  /// To isté jedlo: rovnaké položky v rovnakom množstve.
  bool matches(MealEntry e) {
    String key(String name, double grams, FoodUnit unit) => '$name|${grams.toStringAsFixed(1)}|${unit.name}';
    final mine = [for (final i in items) key(i.name, i.grams, i.unit)]..sort();
    final its = [for (final i in e.items) key(i.name, i.grams, i.unit)]..sort();
    return mine.join('\n') == its.join('\n');
  }
}

extension FavoriteItemValues on FavoriteItem {
  Nutrients get nutrients =>
      Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat, fiber: fiber, alcohol: alcohol, salt: salt);
}

/// Bežná porcia potraviny v [unit].
typedef UsualPortion = ({String name, double amount, FoodUnit unit});

/// Medián, ak sa z neho množstvá väčšinou neodchyľujú o viac než štvrtinu. Inak bežná porcia nie je.
double? usualOf(List<double> amounts) {
  if (amounts.length < 3) return null;
  final sorted = [...amounts]..sort();
  final middle = sorted[sorted.length ~/ 2];
  final near = sorted.where((a) => (a - middle).abs() <= middle / 4).length;
  return near * 2 > sorted.length ? middle : null;
}

/// Bežné porcie, ktoré sa môžu týkať správy [text]. Názvy ostatných potravín sa modelu neposielajú.
List<UsualPortion> usualIn(String text, List<UsualPortion> usual) {
  final said = plain(text);
  // Prvé štyri písmená prežijú skloňovanie: maslo, s maslom, masla.
  bool mentioned(String word) => word.length > 2 && said.contains(word.substring(0, word.length < 4 ? word.length : 4));
  return [
    for (final u in usual)
      if (said.contains(plain(u.name)) || plain(u.name).split(RegExp(r'[\s,()]+')).any(mentioned)) u,
  ].take(20).toList();
}

extension HabitsDb on BefittingDb {
  Future<List<FavoriteEntry>> favoriteMeals() async {
    final found =
        await (select(favorites)
              ..where((f) => f.deletedAt.isNull())
              ..orderBy([(f) => OrderingTerm.asc(f.position), (f) => OrderingTerm.asc(f.rowId)]))
            .get();
    final items =
        await (select(favoriteItems)
              ..where((i) => i.favorite.isIn([for (final f in found) f.id]) & i.deletedAt.isNull())
              ..orderBy([(i) => OrderingTerm.asc(i.rowId)]))
            .get();
    final known = {
      for (final f in await (select(
        foods,
      )..where((f) => f.id.isIn([for (final i in items) ?i.food]) & f.deletedAt.isNull())).get())
        f.id: f,
    };
    return [
      for (final f in found)
        FavoriteEntry(f, [
          for (final i in items)
            if (i.favorite == f.id) _current(i, known[i.food]),
        ]),
    ];
  }

  /// Položka s hodnotami potraviny, ktoré používateľ medzitým mohol opraviť.
  static FavoriteItem _current(FavoriteItem i, Food? f) {
    if (f == null || f.unit != i.unit) return i;
    final n = f.per100.portion(i.grams);
    return i.copyWith(
      kcal: n.kcal,
      protein: n.protein,
      carbs: n.carbs,
      fat: n.fat,
      fiber: n.fiber,
      alcohol: n.alcohol,
      salt: Value(n.salt),
    );
  }

  /// Zapamätá potvrdené jedlo medzi obľúbené. Obľúbené s rovnakým názvom nahradí na jeho mieste.
  Future<String> saveFavorite(MealEntry e, String name, DateTime now) => transaction(() async {
    final same = (await favoriteMeals()).where((f) => plain(f.favorite.name) == plain(name)).firstOrNull;
    if (same != null) await trash(favorites, same.favorite.id, now);
    final f = await into(
      favorites,
    ).insertReturning(FavoritesCompanion.insert(name: name, position: Value.absentIfNull(same?.favorite.position)));
    for (final i in e.items) {
      await into(favoriteItems).insert(
        FavoriteItemsCompanion.insert(
          favorite: f.id,
          name: i.name,
          grams: i.grams,
          unit: Value(i.unit),
          gramsMin: Value(i.gramsMin),
          gramsMax: Value(i.gramsMax),
          state: Value(i.state),
          kcal: i.kcal,
          protein: i.protein,
          carbs: i.carbs,
          fat: i.fat,
          fiber: Value(i.fiber),
          alcohol: Value(i.alcohol),
          salt: Value(i.salt),
          source: i.source,
          confidence: Value(i.confidence),
          food: Value(i.food),
          foodGroup: Value(i.foodGroup),
        ),
      );
    }
    return f.id;
  });

  Future<void> renameFavorite(String id, String name) =>
      (update(favorites)..where((f) => f.id.equals(id))).write(FavoritesCompanion(name: Value(name)));

  /// Presunie obľúbené jedlo na začiatok zoznamu. Prvé sú aj vo widgete.
  Future<void> favoriteFirst(String id) => transaction(() async {
    final first = (await favoriteMeals()).firstOrNull;
    if (first == null || first.favorite.id == id) return;
    await (update(
      favorites,
    )..where((f) => f.id.equals(id))).write(FavoritesCompanion(position: Value(first.favorite.position - 1)));
  });

  /// Zapíše obľúbené jedlo do denníka. Potvrdené je hneď, len ak sú všetky množstvá známe a [review] nechce úpravu.
  Future<({String meal, bool confirmed})> eatFavorite(FavoriteEntry e, DateTime at, {bool review = false}) =>
      transaction(() async {
        final id = await addMeal(at, status: MealStatus.toConfirm);
        for (final i in e.items) {
          await into(mealItems).insert(
            MealItemsCompanion.insert(
              meal: id,
              name: i.name,
              grams: i.grams,
              unit: Value(i.unit),
              gramsMin: Value(i.gramsMin),
              gramsMax: Value(i.gramsMax),
              state: Value(i.state),
              kcal: i.kcal,
              protein: i.protein,
              carbs: i.carbs,
              fat: i.fat,
              fiber: Value(i.fiber),
              alcohol: Value(i.alcohol),
              salt: Value(i.salt),
              source: i.source,
              confidence: Value(i.confidence),
              edited: const Value(true),
              food: Value(i.food),
              foodGroup: Value(i.foodGroup),
            ),
          );
        }
        final confirmed = e.exact && !review;
        if (confirmed) await confirmMeal(id);
        return (meal: id, confirmed: confirmed);
      });

  /// Naučené bežné porcie, najčastejšia prvá. Rátajú sa len množstvá, ktoré používateľ zadal alebo opravil, z každej
  /// potraviny posledných desať. Odhady AI by inak potvrdzovali samy seba.
  Future<List<UsualPortion>> usualPortions() async {
    final q = select(mealItems).join([innerJoin(meals, meals.id.equalsExp(mealItems.meal), useColumns: false)])
      ..where(
        meals.status.equalsValue(MealStatus.confirmed) &
            meals.deletedAt.isNull() &
            mealItems.deletedAt.isNull() &
            mealItems.gramsMin.isNull(),
      )
      ..orderBy([OrderingTerm.desc(meals.at)])
      ..limit(3000);
    final eaten = <(String, FoodUnit), List<MealItem>>{};
    for (final r in await q.get()) {
      final i = r.readTable(mealItems);
      eaten.putIfAbsent((plain(i.name), i.unit), () => []).add(i);
    }
    final often = eaten.values.toList()..sort((a, b) => b.length.compareTo(a.length));
    return [
      for (final l in often)
        if (usualOf([for (final i in l.take(10)) i.grams]) case final amount?)
          (name: l.first.name, amount: amount, unit: l.first.unit),
    ];
  }

  Future<double?> usualPortion(String name, FoodUnit unit) async =>
      (await usualPortions()).where((u) => plain(u.name) == plain(name) && u.unit == unit).firstOrNull?.amount;
}
