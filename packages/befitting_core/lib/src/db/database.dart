import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../day.dart';
import '../expenditure.dart';
import '../llm.dart';
import '../meal_ai.dart';
import '../track.dart';
import 'database.steps.dart';
import 'ids.dart';
import 'tables.dart';

part 'database.g.dart';

/// Podmienka na platné meranie. Prevzaté z Health Connect platí len v deň bez vlastného, inak by sa to isté váženie
/// rátalo dvakrát.
const validMeasure = '''
body_measures.deleted_at IS NULL AND (body_measures.source <> 'health' OR NOT EXISTS (
  SELECT 1 FROM body_measures own WHERE own.day = body_measures.day AND own.kind = body_measures.kind
    AND own.source <> 'health' AND own.deleted_at IS NULL))''';

@DriftDatabase(
  tables: [
    Profiles,
    Foods,
    Recipes,
    RecipeItems,
    Meals,
    MealItems,
    Favorites,
    FavoriteItems,
    Photos,
    BodyMeasures,
    Days,
    Activities,
    TrackPoints,
    KnownRoutes,
    StepDays,
    HealthDays,
    ChangeLogs,
  ],
)
class BefittingDb extends _$BefittingDb {
  BefittingDb(super.executor);

  BefittingDb.file(File file) : super(NativeDatabase.createInBackground(file));

  static const trashDays = 30;

  @override
  int get schemaVersion => 11;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // V transakcii aj s číslom verzie: keď systém appku ukončí uprostred, začne sa nabudúce odznova.
    // Rozrobená databáza by sa už nikdy neotvorila.
    onCreate: (m) => transaction(() async {
      await m.createAll();
      await customStatement('PRAGMA user_version = $schemaVersion');
    }),
    onUpgrade: (m, from, to) => transaction(() => _upgrade(m, from, to)),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await _createHistoryTriggers();
    },
  );

  /// Verziu zapisuje drift po každom kroku.
  late final OnUpgrade _upgrade = stepByStep(
    from1To2: (m, schema) async {
      await m.addColumn(schema.meals, schema.meals.question);
      await m.addColumn(schema.mealItems, schema.mealItems.unit);
    },
    from2To3: (m, schema) => m.addColumn(schema.foods, schema.foods.pack),
    from3To4: (m, schema) => m.addColumn(schema.meals, schema.meals.timeKnown),
    from4To5: (m, schema) => m.addColumn(schema.meals, schema.meals.dayChosen),
    from5To6: (m, schema) async {
      await m.addColumn(schema.meals, schema.meals.failure);
      await m.addColumn(schema.mealItems, schema.mealItems.edited);
      await m.addColumn(schema.mealItems, schema.mealItems.food);
      await protectOldItems();
    },
    from6To7: (m, schema) async {
      await m.addColumn(schema.foods, schema.foods.foodGroup);
      await m.addColumn(schema.mealItems, schema.mealItems.foodGroup);
    },
    from7To8: (m, schema) async {
      await m.createTable(schema.favorites);
      await m.createTable(schema.favoriteItems);
      await m.createIndex(schema.favoriteItemsFavorite);
    },
    from8To9: (m, schema) async {
      await m.addColumn(schema.foods, schema.foods.salt);
      await m.addColumn(schema.mealItems, schema.mealItems.salt);
      await m.addColumn(schema.favoriteItems, schema.favoriteItems.salt);
    },
    from9To10: (m, schema) => m.createTable(schema.healthDays),
    from10To11: (m, schema) => m.alterTable(TableMigration(schema.days)),
  );

  /// Položkám spred verzie 6 doplní `edited` a `food`. Potrebuje to migrácia aj obnova staršej zálohy.
  Future<void> protectOldItems() async {
    // Kto starú položku zadal, sa už nevie. Model preto nesmie zmeniť žiadnu.
    await customStatement('UPDATE meal_items SET edited = 1 WHERE deleted_at IS NULL');
    // Potvrdené jedlá svoje potraviny už uložili. Ak sa potravina nenájde, platí vlastné id položky:
    // zopakovanie jedla ju potom nevytvorí znova.
    await customStatement('''
      UPDATE meal_items SET food = COALESCE(
        (SELECT f.id FROM foods f WHERE f.name = meal_items.name ORDER BY f.deleted_at IS NOT NULL, f.rowid DESC LIMIT 1),
        id)
      WHERE source IN ('packaging', 'manual') AND name <> '$unnamedFood'
        AND meal IN (SELECT id FROM meals WHERE status = 'confirmed')''');
  }

  Iterable<TableInfo> get _records => allTables.where((t) => t.columnsByName.containsKey('deleted_at'));

  /// Spúšťače sú dočasné a vznikajú pri každom otvorení zo skutočných stĺpcov, preto ich
  /// migrácie nemusia udržiavať.
  Future<void> _createHistoryTriggers() async {
    for (final t in [..._records, days, stepDays]) {
      final name = t.actualTableName;
      final key = t.primaryKey.single.name;
      final columns = t.$columns.map((c) => c.name);
      await customStatement('''
        CREATE TEMP TRIGGER IF NOT EXISTS history_$name AFTER UPDATE ON main.$name
        WHEN ${columns.map((c) => 'OLD."$c" IS NOT NEW."$c"').join(' OR ')}
        BEGIN
          INSERT INTO change_logs (changed_table, record, at, old_value)
          VALUES ('$name', OLD."$key", CAST(unixepoch('subsec') * 1000 AS INTEGER),
                  json_object(${columns.map((c) => "'$c', OLD.\"$c\"").join(', ')}));
        END''');
    }
  }

  /// Presunie záznam do koša, po [trashDays] dňoch ho odstráni [purge].
  ///
  /// Položky jedla, fotky a body trasy sa neoznačujú, zmiznú so svojím rodičom.
  Future<void> trash<T extends Record, D>(TableInfo<T, D> table, String id, DateTime now) =>
      _setDeleted(table, id, now.millisecondsSinceEpoch);

  Future<void> restore<T extends Record, D>(TableInfo<T, D> table, String id) => _setDeleted(table, id, null);

  Future<void> _setDeleted(TableInfo table, String id, int? at) => customUpdate(
    'UPDATE ${table.actualTableName} SET deleted_at = ? WHERE id = ?',
    variables: [Variable<int>(at), Variable<String>(id)],
    updates: {table},
  );

  /// Natrvalo odstráni staré záznamy z koša aj s ich históriou. Vráti cesty fotiek na zmazanie.
  Future<List<String>> purge(DateTime now) => transaction(() async {
    final limit = now.subtract(const Duration(days: trashDays)).millisecondsSinceEpoch;
    Future<Set<String>> photoPaths() async => {for (final p in await select(photos).get()) p.path};
    final before = await photoPaths();
    // Recepty pred potravinami: potravina z platného receptu zostane.
    final order = <TableInfo>[recipeItems, recipes, ..._records.where((t) => t != recipeItems && t != recipes)];
    for (final t in order) {
      final used = t == foods ? 'AND id NOT IN (SELECT food FROM recipe_items)' : '';
      await customUpdate(
        'DELETE FROM ${t.actualTableName} WHERE deleted_at <= ? $used',
        variables: [Variable<int>(limit)],
        updates: {t},
        updateKind: UpdateKind.delete,
      );
    }
    for (final t in _records) {
      final name = t.actualTableName;
      await customStatement(
        "DELETE FROM change_logs WHERE changed_table = '$name' AND record NOT IN (SELECT id FROM $name)",
      );
    }
    // Deň sa nemaže, zmazaná poznámka by v jeho histórii inak zostala navždy.
    await customStatement("DELETE FROM change_logs WHERE changed_table = 'days' AND at <= ?", [limit]);
    return before.difference(await photoPaths()).toList();
  });

  SimpleSelectStatement<$BodyMeasuresTable, BodyMeasure> _weights() =>
      select(bodyMeasures)..where((m) => m.kind.equalsValue(MeasureKind.weight) & const CustomExpression(validMeasure));

  /// Váha platná vo chvíli [ms]: posledná dovtedy zapísaná, inak prvá neskoršia.
  Future<double?> weightAt(int ms) async {
    final before = _weights()
      ..where((m) => m.at.isSmallerOrEqualValue(ms))
      ..orderBy([(m) => OrderingTerm.desc(m.at)])
      ..limit(1);
    final after = _weights()
      ..orderBy([(m) => OrderingTerm.asc(m.at)])
      ..limit(1);
    return (await before.getSingleOrNull() ?? await after.getSingleOrNull())?.value;
  }

  /// Zapíše dnešnú váhu. Druhý zápis v ten istý deň je oprava prvého.
  Future<void> setWeight(double kg, DateTime now, {int dayEndHour = 4}) =>
      setMeasure(MeasureKind.weight, kg, now, dayEndHour: dayEndHour);

  /// Posledné merania od najnovšieho, najviac jedno ručné za deň.
  Future<List<BodyMeasure>> measures(MeasureKind kind, {int limit = 60}) =>
      (select(bodyMeasures)
            ..where((m) => m.kind.equalsValue(kind) & const CustomExpression(validMeasure))
            ..orderBy([(m) => OrderingTerm.desc(m.at)])
            ..limit(limit))
          .get();

  /// Posledné meranie najneskôr v dni [day], `null` = dovtedy žiadne.
  Future<BodyMeasure?> lastMeasure(MeasureKind kind, String day) =>
      (select(bodyMeasures)
            ..where(
              (m) => m.kind.equalsValue(kind) & m.day.isSmallerOrEqualValue(day) & const CustomExpression(validMeasure),
            )
            ..orderBy([(m) => OrderingTerm.desc(m.day), (m) => OrderingTerm.desc(m.at)])
            ..limit(1))
          .getSingleOrNull();

  Future<Profile> profile() async =>
      await (select(profiles)..limit(1)).getSingleOrNull() ??
      await into(profiles).insertReturning(ProfilesCompanion.insert());

  Future<void> saveProfile(Profile p) => update(profiles).replace(p);

  Future<void> setMeasure(MeasureKind kind, double value, DateTime now, {int dayEndHour = 4}) => transaction(() async {
    final day = dayKey(dayOf(now.toUtc(), now.timeZoneOffset, endHour: dayEndHour));
    final fixed =
        await (update(bodyMeasures)..where(
              (m) =>
                  m.kind.equalsValue(kind) &
                  m.source.equalsValue(RecordSource.manual) &
                  m.day.equals(day) &
                  m.deletedAt.isNull(),
            ))
            .write(BodyMeasuresCompanion(value: Value(value)));
    if (fixed > 0) return;
    await into(bodyMeasures).insert(
      BodyMeasuresCompanion.insert(
        at: now.millisecondsSinceEpoch,
        utcOffsetMin: now.timeZoneOffset.inMinutes,
        day: day,
        kind: kind,
        value: value,
        source: RecordSource.manual,
      ),
    );
  });

  /// Zapíše kroky skončených dní z krokomera telefónu. Opakované volanie nič nezmení.
  Future<void> saveSteps(Map<String, int> days) => batch(
    (b) => b.insertAllOnConflictUpdate(stepDays, [
      for (final MapEntry(:key, :value) in days.entries)
        StepDaysCompanion.insert(day: key, steps: value, source: RecordSource.phone),
    ]),
  );

  /// Kroky skončených dní, kľúč je deň.
  Future<Map<String, int>> steps() async => {for (final d in await select(stepDays).get()) d.day: d.steps};

  static String trackOrigin(String trackId) => 'track:$trackId';

  /// Uloží ukončenú trasu a vráti jej energiu, `null` pri pohybe bez trasy alebo bez známej váhy.
  ///
  /// Opakované volanie nič nezdvojí, len prepočíta dĺžku, energiu a výšky, ak sa zmenila váha alebo výpočet. Bežiaci záznam
  /// a trasu, o ktorej má rozhodnúť používateľ, neukladá.
  Future<double?> saveTrack(Track t) async => (await saveTracks([t]))[t];

  /// To isté pre viac trás. Nezmenené trasy stoja spolu len dva dotazy.
  Future<Map<Track, double?>> saveTracks(List<Track> tracks) async {
    if (tracks.isEmpty) return const {};
    final weights = await (_weights()..orderBy([(m) => OrderingTerm.asc(m.at)])).get();
    final saved = {for (final a in await (select(activities)..where((a) => a.origin.isNotNull())).get()) a.origin!: a};
    final out = <Track, double?>{};
    for (final t in tracks) {
      final weight = (weights.where((m) => m.at <= t.startMs).lastOrNull ?? weights.firstOrNull)?.value;
      out[t] = await _saveTrack(t, weight, saved[trackOrigin(t.id)]);
    }
    return out;
  }

  Future<double?> _saveTrack(Track t, double? weight, Activity? old) async {
    final energy = weight == null || !t.hasRoute && t.described == null ? null : t.energyKcal(weight);
    if (t.kind == null || t.kind == TrackKind.ask) return energy;
    final route = t.kind == TrackKind.walk && t.hasRoute;
    final kind = switch (t.kind!) {
      TrackKind.indoor => ActivityKind.indoor,
      TrackKind.unplaced => ActivityKind.unplaced,
      _ => ActivityKind.values.byName(t.sport.name),
    };
    final climb = route ? t.climbing : null;
    final distance = route ? t.distanceM : null;
    final method = climb == null || t.byHand != null
        ? null
        : t.fromTerrain
        ? HeightMethod.terrain
        : HeightMethod.barometer;
    final sameHeights = old?.ascentM == climb?.ascentM && old?.descentM == climb?.descentM;
    final sameTime = old?.at == t.startMs && old?.endAt == t.endMs;
    if (old?.kind == kind && old?.energyKcal == energy && old?.distanceM == distance && sameHeights && sameTime) {
      return energy;
    }
    await transaction(() async {
      if (old != null) {
        await (update(activities)..where((a) => a.id.equals(old.id))).write(
          ActivitiesCompanion(
            kind: Value(kind),
            at: Value(t.startMs),
            endAt: Value(t.endMs),
            day: Value(dayKey(t.day)),
            steps: Value(t.steps),
            distanceM: Value(distance),
            energyKcal: Value(energy),
            ascentM: Value(climb?.ascentM),
            descentM: Value(climb?.descentM),
            heightMethod: Value(method),
          ),
        );
        if (sameHeights && sameTime && old.distanceM == distance) return;
        await (delete(trackPoints)..where((p) => p.activity.equals(old.id))).go();
        if (route) await _savePoints(old.id, t);
        return;
      }
      final row = await into(activities).insertReturning(
        ActivitiesCompanion.insert(
          at: t.startMs,
          endAt: t.endMs,
          utcOffsetMin: t.utcOffset.inMinutes,
          day: dayKey(t.day),
          kind: kind,
          distanceM: Value(distance),
          ascentM: Value(climb?.ascentM),
          descentM: Value(climb?.descentM),
          energyKcal: Value(energy),
          steps: Value(t.steps),
          heightMethod: Value(method),
          origin: Value(trackOrigin(t.id)),
        ),
      );
      if (route) await _savePoints(row.id, t);
    });
    return energy;
  }

  Future<void> _savePoints(String activity, Track t) => batch(
    (b) => b.insertAll(trackPoints, [
      for (final p in t.points)
        TrackPointsCompanion.insert(
          activity: activity,
          at: p.timeMs,
          lat: p.lat,
          lon: p.lon,
          accuracyM: p.accuracyM,
          pressureHpa: Value(t.pressureAt(p.timeMs)),
          heightM: Value(t.heightAt(p.timeMs)),
        ),
    ], mode: InsertMode.insertOrReplace),
  );

  /// Presunie do koša trasu uloženú zo záznamu [trackId], ak v databáze je.
  Future<void> trashTrack(String trackId, DateTime now) async {
    final q = select(activities)..where((a) => a.origin.equals(trackOrigin(trackId)));
    if (await q.getSingleOrNull() case final a?) await trash(activities, a.id, now);
  }

  Future<List<KnownRoute>> namedRoutes() => (select(knownRoutes)..where((r) => r.deletedAt.isNull())).get();

  Future<void> nameRoute(String name, String shape) =>
      into(knownRoutes).insert(KnownRoutesCompanion.insert(name: name, shape: shape));

  Future<void> renameRoute(String id, String name) =>
      (update(knownRoutes)..where((r) => r.id.equals(id))).write(KnownRoutesCompanion(name: Value(name)));
}
