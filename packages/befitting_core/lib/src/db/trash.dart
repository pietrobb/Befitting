import 'package:drift/drift.dart';

import 'database.dart';
import 'meals.dart';
import 'tables.dart';

/// Zmazaný záznam: [MealEntry], [BodyMeasure], [Food], [Recipe] alebo [Favorite]. Trasy majú v koši aj súbor, vracia ich
/// appka.
typedef Trashed = ({Object record, DateTime at});

extension TrashDb on BefittingDb {
  /// Čo používateľ zmazal, od naposledy zmazaného.
  Future<List<Trashed>> trashed() async {
    DateTime at(int? ms) => DateTime.fromMillisecondsSinceEpoch(ms!);
    return [
      for (final e in await trashedMeals()) (record: e, at: at(e.meal.deletedAt)),
      for (final m in await (select(bodyMeasures)..where((m) => m.deletedAt.isNotNull())).get())
        (record: m, at: at(m.deletedAt)),
      for (final f in await (select(foods)..where((f) => f.deletedAt.isNotNull())).get())
        (record: f, at: at(f.deletedAt)),
      for (final r in await (select(recipes)..where((r) => r.deletedAt.isNotNull())).get())
        (record: r, at: at(r.deletedAt)),
      for (final f in await (select(favorites)..where((f) => f.deletedAt.isNotNull())).get())
        (record: f, at: at(f.deletedAt)),
    ]..sort((a, b) => b.at.compareTo(a.at));
  }

  /// Vráti záznam z koša. Čo ho medzitým nahradilo, ide do koša namiesto neho: iné meranie toho istého dňa, výrobok
  /// s rovnakým kódom, recept alebo obľúbené jedlo s rovnakým názvom.
  Future<void> restoreTrashed(Object record, DateTime now) => transaction(() async {
    Future<void> swap<T extends Record, D>(TableInfo<T, D> table, String id, Expression<bool> Function(T) same) async {
      await (update(table)..where((t) => same(t) & t.deletedAt.isNull())).write(
        RawValuesInsertable({'deleted_at': Variable(now.millisecondsSinceEpoch)}),
      );
      await restore(table, id);
    }

    switch (record) {
      case MealEntry(:final meal):
        await restore(meals, meal.id);
      case final BodyMeasure m when m.source == RecordSource.manual:
        await swap(
          bodyMeasures,
          m.id,
          (o) => o.day.equals(m.day) & o.kind.equalsValue(m.kind) & o.source.equalsValue(RecordSource.manual),
        );
      case final BodyMeasure m:
        await restore(bodyMeasures, m.id);
      case Food(:final id, :final barcode?):
        await swap(foods, id, (o) => o.barcode.equals(barcode));
      case Food(:final id):
        await restore(foods, id);
      case Recipe(:final id, :final name):
        await swap(recipes, id, (o) => o.name.equals(name));
      case Favorite(:final id, :final name):
        await swap(favorites, id, (o) => o.name.equals(name));
      default:
        throw ArgumentError.value(record);
    }
  });

  Future<void> restoreTrack(String trackId) =>
      (update(activities)..where((a) => a.origin.equals(BefittingDb.trackOrigin(trackId)))).write(
        const ActivitiesCompanion(deletedAt: Value(null)),
      );
}
