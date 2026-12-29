import 'dart:io';

import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:test/test.dart' hide isNull;
import 'package:test/test.dart' as t show isNull;

import 'generated_migrations/schema.dart';

/// Snímky schém sú v `drift_schemas`. Pri zmene tabuliek: zvýšiť `schemaVersion`, spustiť
/// `drift_dev make-migrations` a `drift_dev schema generate`, napísať migráciu.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final verifier = SchemaVerifier(GeneratedHelper());

  test('tabuľky v kóde sedia so snímkou aktuálnej verzie', () async {
    final db = BefittingDb(NativeDatabase.memory());
    expect(GeneratedHelper.versions.last, db.schemaVersion);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    await db.close();
  });

  for (final version in GeneratedHelper.versions) {
    test('databáza verzie $version sa otvorí a nestratí dáta', () async {
      final old = await verifier.schemaAt(version);
      // Stĺpce verzie 1. Migrácie ich musia previesť, tento zápis sa nemení.
      old.rawDatabase.execute('''
        INSERT INTO meals (id, at, utc_offset_min, day, part, status)
        VALUES ('m1', 1777604400000, 120, '2026-05-01', 'lunch', 'confirmed');
        INSERT INTO meal_items (id, meal, name, grams, kcal, protein, carbs, fat, source)
        VALUES ('i1', 'm1', 'chlieb', 60, 150, 5, 29, 1, 'packaging');
        INSERT INTO body_measures (id, at, utc_offset_min, day, kind, value, source)
        VALUES ('b1', 1777604400000, 120, '2026-05-01', 'weight', 98.4, 'manual');
        INSERT INTO days (day, closed) VALUES ('2026-05-01', 1), ('2026-05-02', 0);
      ''');
      final db = BefittingDb(old.newConnection());
      await verifier.migrateAndValidate(db, db.schemaVersion);
      final item = await db.select(db.mealItems).getSingle();
      expect((item.meal, item.name, item.kcal, item.source), ('m1', 'chlieb', 150, ValueSource.packaging));
      if (version < 6) {
        // Zopakovanie jedla zo staršej verzie nesmie vrátiť potravinu, ktorú používateľ zmazal alebo opravil.
        await db.confirmMeal(await db.copyMeal((await db.mealById('m1'))!, DateTime(2026, 5, 2, 12)));
        expect(await db.ownFoods(), isEmpty);
        expect(item.edited, isTrue);
      }
      if (version < 7) {
        expect(item.foodGroup, t.isNull);
        expect((await db.sources(DateTime.utc(2026, 5), DateTime.utc(2026, 5))).single.name, 'Pečivo');
      }
      if (version < 8) {
        await db.saveFavorite((await db.mealById('m1'))!, 'Chlieb', DateTime(2026, 5, 2));
        expect((await db.favoriteMeals()).single.total.kcal, 150);
      }
      if (version < 10) {
        await db.saveHealthDays(const [HealthDay(day: '2026-05-01', steps: 8000)]);
        expect((await db.healthByDay()).values.single.steps, 8000);
      }
      expect(
        {for (final d in await db.select(db.days).get()) d.day: d.closed},
        {'2026-05-01': true, '2026-05-02': false},
      );
      await db.saveDayNote('2026-05-03', mood: Feeling.good);
      expect((await db.dayNote('2026-05-03'))!.closed, t.isNull);
      expect(item.salt, t.isNull, reason: 'pri starých jedlách sa soľ nevie, nie je nulová');
      expect((await db.mealById('m1'))!.meal.part, DayPart.lunch);
      expect(await db.weightAt(1777604400000), 98.4);
      await db.close();
    });
  }

  // Systém môže appku ukončiť kedykoľvek, aj medzi dvoma príkazmi prechodu.
  test('prerušené vytváranie databázy sa pri ďalšom otvorení dokončí', () async {
    final dir = Directory.systemTemp.createTempSync('befitting');
    for (var after = 0, stopped = true; stopped; after++) {
      final file = File('${dir.path}/$after.db');
      stopped = await _openAndStop(NativeDatabase(file), after);
      final db = BefittingDb(NativeDatabase(file));
      expect(await db.select(db.meals).get(), isEmpty, reason: 'prerušené po $after príkazoch');
      await db.validateDatabaseSchema();
      await db.close();
    }
    dir.deleteSync(recursive: true);
  });

  for (final version in GeneratedHelper.versions.where((v) => v != GeneratedHelper.versions.last)) {
    test('prerušený prechod z verzie $version sa pri ďalšom otvorení dokončí', () async {
      for (var after = 0, stopped = true; stopped; after++) {
        final old = await verifier.schemaAt(version);
        old.rawDatabase.execute('''
          INSERT INTO meals (id, at, utc_offset_min, day, part, status)
          VALUES ('m1', 1777604400000, 120, '2026-05-01', 'lunch', 'confirmed')''');
        stopped = await _openAndStop(old.newConnection(), after);
        final db = BefittingDb(old.newConnection());
        await verifier.migrateAndValidate(db, db.schemaVersion);
        expect((await db.select(db.meals).getSingle()).id, 'm1', reason: 'prerušené po $after príkazoch');
        await db.close();
      }
    });
  }
}

/// Otvorí databázu a po [after] príkazoch ju preruší. `false` = otvorila sa skôr.
Future<bool> _openAndStop(QueryExecutor to, int after) async {
  final db = BefittingDb(to.interceptWith(_Stop(after)));
  try {
    await db.customSelect('SELECT 1').get();
    return false;
  } on _Stopped {
    return true;
  } finally {
    await db.close();
  }
}

class _Stopped implements Exception {}

class _Stop extends QueryInterceptor {
  _Stop(this.left);

  int left;

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      executor.ensureOpen(user is _Opening ? user : _Opening(user, this));

  @override
  Future<void> runCustom(QueryExecutor executor, String statement, List<Object?> args) {
    // Ukončená appka už nespraví nič. Drift výnimku pri zápise verzie zahodí a pokračoval by ďalším krokom.
    if (left-- <= 0) throw _Stopped();
    return executor.runCustom(statement, args);
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) {
    if (left < 0) throw _Stopped();
    return inner.send();
  }
}

/// Príkazy prechodu idú inak mimo [QueryInterceptor].
class _Opening implements QueryExecutorUser {
  _Opening(this.user, this.stop);

  final QueryExecutorUser user;
  final _Stop stop;

  @override
  int get schemaVersion => user.schemaVersion;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      user.beforeOpen(executor.interceptWith(stop), details);
}
