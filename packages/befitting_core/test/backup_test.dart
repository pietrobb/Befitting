import 'dart:convert';
import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show TableInfo, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

/// Celá databáza naraz v tvare zálohy verzie 1, akú robili staršie appky.
extension WholeDump on BefittingDb {
  Future<Map<String, Object?>> dump() async {
    final tables = <String, Map<String, Object?>>{
      for (final t in allTables)
        t.actualTableName: {
          'columns': [for (final c in t.$columns) c.name],
          'rows': <Object?>[],
        },
    };
    await dumpParts((p) => (tables[p['table']]!['rows']! as List).addAll(p['rows']! as List));
    return {'format': 1, 'schema': schemaVersion, 'tables': tables};
  }

  Future<void> load(Map<String, Object?> dump) =>
      loadParts(partsOf(dump), format: dump['format']! as int, schema: dump['schema']! as int);
}

void main() {
  final today = DateTime.utc(2026, 5, 2);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final at = DateTime(2026, 5, 1, 12, 30);
  late BefittingDb db;
  late BefittingDb other;

  setUp(() {
    db = BefittingDb(NativeDatabase.memory());
    other = BefittingDb(NativeDatabase.memory());
  });
  tearDown(() async {
    await db.close();
    await other.close();
  });

  Track track() {
    final t = at.toUtc().millisecondsSinceEpoch;
    return Track.parse(
      'a',
      [
        'S;$t;0;120',
        for (var i = 0; i <= 100; i++) 'P;${t + i * 10000};${45 + i * 0.00015};10;5;0;0',
        for (var s = 0; s <= 1000; s += 5) 'B;${t + s * 1000};${950 - s * 0.005}',
        'K;${t + 5000};1300',
        'E;${t + 1000000};WALK;test',
      ].join('\n'),
    );
  }

  /// Aspoň jeden riadok v každej tabuľke, aby skúška zachytila aj zabudnutú.
  Future<void> fill() async {
    await db.saveProfile((await db.profile()).copyWith(heightCm: const Value(180), sex: const Value(Sex.male)));
    await db.setWeight(98.4, at);
    await db.setWeight(98.2, at); // oprava, vznikne história
    await db.setMeasure(MeasureKind.waist, 101, at);
    final m = await db.addMeal(at, text: 'chlieb; "domáci"', photoPaths: [('photos/x.jpg', PhotoKind.plate)]);
    await db.addItem(
      m,
      const FoodDraft(
        name: '=chlieb',
        amount: 60,
        unit: FoodUnit.g,
        per100: Nutrients(kcal: 250, protein: 8.55, carbs: 48, fat: 1),
        source: ValueSource.packaging,
      ),
    );
    await db.confirmMeal(m);
    await db.saveFavorite((await db.mealById(m))!, 'raňajky', at);
    await db.addMeal(at, text: 'nepotvrdené');
    await db.setClosed('2026-05-01', closed: true);
    await db.saveSteps({'2026-05-01': 7000, '2026-05-02': 10});
    await db.saveHealthDays(const [HealthDay(day: '2026-05-01', steps: 8000, sleepMin: 420)]);
    await db.saveTrack(track());
    await db.into(db.knownRoutes).insert(KnownRoutesCompanion.insert(name: 'okruh', shape: 'x'));
    final r = await db.into(db.recipes).insertReturning(RecipesCompanion.insert(name: 'polievka', cookedGrams: 800));
    final food = (await db.ownFoods()).single;
    await db.into(db.recipeItems).insert(RecipeItemsCompanion.insert(recipe: r.id, food: food.id, grams: 200));
  }

  Future<Map<String, int>> rows(BefittingDb d) async => {
    for (final TableInfo t in d.allTables) t.actualTableName: (await d.select(t).get()).length,
  };

  Future<Map<String, Object?>> viaFile(Map<String, Object?> dump) async =>
      jsonDecode(jsonEncode(dump)) as Map<String, Object?>;

  test('záloha a obnova v novej appke dá rovnaké záznamy aj súčty (T13)', () async {
    await fill();
    final before = await rows(db);
    expect(before.values, everyElement(greaterThan(0)), reason: '$before');
    await other.setWeight(50, at); // obnova nahradí, nepripája
    await other.load(await viaFile(await db.dump()));
    expect(await rows(other), before);
    expect(await other.dump(), await db.dump());
    expect(await other.csvFiles(today), await db.csvFiles(today));
    expect((await other.profile()).heightCm, 180);
  });

  test('chybná alebo novšia záloha nič nezmení', () async {
    await fill();
    final before = await db.dump();
    final broken = await viaFile(before);
    ((broken['tables'] as Map)['photos'] as Map)['rows'][0][2] = 'nie-je'; // fotka jedla, ktoré neexistuje
    for (final bad in [
      {...before, 'schema': db.schemaVersion + 1},
      {...before, 'format': backupFormat + 1},
      {
        ...before,
        'tables': {
          'meals': {
            'columns': ['id) VALUES (1); --'],
            'rows': [
              ['x'],
            ],
          },
        },
      },
    ]) {
      await expectLater(db.load(bad), throwsFormatException);
    }
    await expectLater(db.load(broken), throwsA(anything));
    expect(await db.dump(), before);
  });

  test('veľká tabuľka ide po častiach a nič sa nestratí ani nezdvojí', () async {
    const many = 2 * backupRows + 7;
    await db.batch(
      (b) => b.insertAll(db.stepDays, [
        for (var i = 0; i < many; i++) StepDaysCompanion.insert(day: '$i', steps: i, source: RecordSource.phone),
      ]),
    );
    final parts = <BackupPart>[];
    await db.dumpParts(parts.add);
    expect([for (final p in parts) (p['rows']! as List).length], [backupRows, backupRows, 7]);
    await other.loadParts(parts, format: backupFormat, schema: other.schemaVersion);
    expect(await other.select(other.stepDays).get(), await db.select(db.stepDays).get());
    // Chyba v poslednej časti vráti aj všetky predošlé.
    final broken = [
      ...parts.take(2),
      {
        ...parts.last,
        'columns': ['x'],
      },
    ];
    await expectLater(
      other.loadParts(broken, format: backupFormat, schema: other.schemaVersion),
      throwsFormatException,
    );
    expect(await other.select(other.stepDays).get(), hasLength(many));
  });

  test('záloha zo staršej verzie bez nového stĺpca sa načíta', () async {
    await fill();
    final old = await viaFile(await db.dump());
    old['schema'] = 1;
    final items = (old['tables'] as Map)['meal_items'] as Map;
    final i = (items['columns'] as List).indexOf('unit');
    (items['columns'] as List).removeAt(i);
    for (final r in items['rows'] as List) {
      (r as List).removeAt(i);
    }
    await other.load(old);
    expect((await other.select(other.mealItems).getSingle()).unit, FoodUnit.g);
  });

  /// Záloha, akú spravila appka s databázou verzie 5.
  Future<Map<String, Object?>> asVersion5(BefittingDb d) async {
    final old = await viaFile(await d.dump());
    old['schema'] = 5;
    for (final (table, column) in [('meals', 'failure'), ('meal_items', 'edited'), ('meal_items', 'food')]) {
      final t = (old['tables'] as Map)[table] as Map;
      final i = (t['columns'] as List).indexOf(column);
      (t['columns'] as List).removeAt(i);
      for (final r in t['rows'] as List) {
        (r as List).removeAt(i);
      }
    }
    return old;
  }

  for (final deleted in [false, true]) {
    test('zopakovanie jedla zo starej zálohy nevráti ${deleted ? 'zmazanú' : 'opravenú'} potravinu', () async {
      const curd = Nutrients(kcal: 180, protein: 12, carbs: 4, fat: 5);
      final m = await db.addMeal(at, text: 'tvaroh');
      await db.addItem(m, const FoodDraft(name: 'Tvaroh', amount: 200, per100: curd, source: ValueSource.manual));
      await db.confirmMeal(m);
      final food = (await db.ownFoods()).single;
      if (deleted) {
        await db.trash(db.foods, food.id, at);
      } else {
        const right = Nutrients(kcal: 98, protein: 12, carbs: 4, fat: 5);
        await db.saveFood(id: food.id, name: 'Tvaroh', per100: right, source: ValueSource.manual);
      }
      final history = (await db.select(db.changeLogs).get()).length;

      await other.load(await asVersion5(db));
      expect(await other.select(other.changeLogs).get(), hasLength(history)); // obnova nie je úprava používateľa
      await other.confirmMeal(await other.copyMeal((await other.mealById(m))!, at.add(const Duration(days: 1))));
      expect([for (final f in await other.ownFoods()) f.kcal], deleted ? isEmpty : [98]);
      expect([for (final f in await other.ownList()) f.per100.kcal], deleted ? isEmpty : [98]);
    });
  }

  test('AI po obnove starej zálohy neprepíše opravené množstvo', () async {
    const rice = FoodDraft(
      name: 'ryža',
      amount: 200,
      per100: Nutrients(kcal: 130, protein: 2.7, carbs: 28, fat: 0.3),
      source: ValueSource.aiEstimate,
    );
    final m = await db.addMeal(at, text: 'ryža', status: MealStatus.toConfirm);
    await db.addItem(m, rice, byUser: false);
    await db.setAmount((await db.mealById(m))!.items.single, 320);

    await other.load(await asVersion5(db));
    Map<String, Object?> item(String name, int amount) => {
      'name': name,
      'amount': amount,
      'unit': 'g',
      'state': 'as_eaten',
      'amount_source': 'estimate',
      'list_name': null,
      'per_100': {'kcal': 130, 'protein': 3, 'carbs': 28, 'fat': 0},
      'value_source': 'estimate',
      'confidence': 0.9,
    };
    final reply = jsonEncode({
      'eaten_at': null,
      'part': null,
      'question': null,
      'items': [item('ryža', 200), item('hrášok', 50)],
    });
    await other.answerQuestion((await other.mealById(m))!.meal, 'varená');
    await other.analyzeMeal(m, ask: (_, _, _) async => reply, readPhoto: (_) async => throw StateError('bez fotky'));
    final e = (await other.mealById(m))!;
    expect(e.meal.status, MealStatus.toConfirm);
    expect([for (final i in e.items) (i.name, i.grams)], [('ryža', 320.0), ('hrášok', 50.0)]);
  });

  test('zmazanie vyprázdni každú tabuľku', () async {
    await fill();
    await db.clear();
    expect((await rows(db)).values, everyElement(0));
  });

  test('po zmazaní sa údaje nedajú vyčítať ani zo súboru', () async {
    final dir = Directory.systemTemp.createTempSync('befitting');
    final file = File('${dir.path}/b.db');
    final onDisk = BefittingDb.file(file);
    await onDisk.addMeal(at, text: 'tajný koláč');
    bool found() => latin1.decode(file.readAsBytesSync()).contains(latin1.decode(utf8.encode('tajný koláč')));
    expect(found(), isTrue);
    await onDisk.wipe();
    expect(await onDisk.counts(), (meals: 0, tracks: 0, measures: 0, photos: 0));
    await onDisk.close();
    expect(found(), isFalse);
    dir.deleteSync(recursive: true);
  });

  test('počty nerátajú kôš', () async {
    await fill();
    expect(await db.counts(), (meals: 2, tracks: 1, measures: 2, photos: 1));
    await db.trashTrack('a', at);
    for (final m in await db.select(db.meals).get()) {
      await db.trash(db.meals, m.id, at);
    }
    expect(await db.counts(), (meals: 0, tracks: 0, measures: 2, photos: 0));
  });

  test('tabuľky pre Excel', () async {
    expect((await db.csvFiles(today))['miery.csv'], '\uFEFFdeň;čas;miera;hodnota;jednotka\r\n');
    await fill();
    final files = await db.csvFiles(today);
    List<String> lines(String name) => files[name]!.substring(1).trimRight().split('\r\n');
    expect(lines('dni.csv').first, startsWith('deň;uzavretý;príjem kcal;'));
    expect(lines('dni.csv')[1], startsWith('2026-05-01;áno;150;5,13;28,8;0,6;0;0;;98,2;101;8000;'));
    expect(lines('dni.csv')[2], startsWith('2026-05-02;nie;;'));
    expect(lines('jedla.csv'), hasLength(2)); // len potvrdené
    expect(lines('jedla.csv')[1], '2026-05-01;2026-05-01 12:30;obed;"chlieb; ""domáci""";150;5,13;28,8;0,6;0;0;');
    expect(lines('polozky.csv')[1], contains(";'=chlieb;60;g;150;"));
    expect(lines('polozky.csv')[1], endsWith(';obal'));
    expect(lines('miery.csv'), hasLength(3));
    expect(lines('aktivity.csv')[1], contains(';16;chôdza;'));
  });

  test('oprava starej váhy zostane v histórii', () async {
    await db.setWeight(89, at);
    final m = (await db.measures(MeasureKind.weight)).single;
    await db.fixMeasure(m.id, 98);
    expect((await db.measures(MeasureKind.weight)).single.value, 98);
    expect(await db.select(db.changeLogs).get(), hasLength(1));
  });

  group('GPX', () {
    int points(String s) => '<trkpt'.allMatches(s).length;

    test('má všetky body s časom', () {
      final s = gpx([track()]);
      expect(points(s), 101);
      expect(s, contains('<name>2026-05-01 '));
      expect(s, contains('<trkpt lat="45.0" lon="10.0"><time>${at.toUtc().toIso8601String()}</time>'));
    });

    test('okolie začiatku a konca sa dá vynechať', () {
      final s = gpx([track()], hideM: 200);
      // Bod je každých 16,7 m, na oboch koncoch ich chýba 12.
      expect(points(s), 77);
      expect(s, isNot(contains('lat="45.0"')));
      expect(points(gpx([track()], hideM: 5000)), 0);
    });
  });
}
