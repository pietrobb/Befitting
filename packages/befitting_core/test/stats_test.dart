import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final today = DateTime.utc(2026, 5, 28);
  DateTime ago(int days) => today.subtract(Duration(days: days));
  late BefittingDb db;
  setUp(() => db = BefittingDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> eat(
    DateTime day,
    double kcal, {
    int hour = 12,
    String name = 'x',
    double alcohol = 0,
    bool confirm = true,
  }) async {
    final id = await db.addMeal(DateTime(day.year, day.month, day.day, hour), status: MealStatus.toConfirm);
    await db.addItem(
      id,
      FoodDraft(
        name: name,
        amount: 100,
        per100: Nutrients(kcal: kcal, alcohol: alcohol),
        source: ValueSource.table,
      ),
    );
    if (confirm) await db.confirmMeal(id);
  }

  test('živiny dňa sú súčtom potvrdených jedál', () async {
    for (final confirm in [true, true, false]) {
      final id = await db.addMeal(DateTime(2026, 5, 27, confirm ? 8 : 18), status: MealStatus.toConfirm);
      await db.addItem(
        id,
        const FoodDraft(
          name: 'x',
          amount: 200,
          per100: Nutrients(kcal: 100, protein: 5, carbs: 10, fat: 3, fiber: 2, alcohol: 1),
          source: ValueSource.table,
        ),
      );
      if (confirm) await db.confirmMeal(id);
    }
    final n = (await db.intakeByDay(ago(6), today))[ago(1)]!.nutrients;
    expect((n.kcal, n.protein, n.carbs, n.fat, n.fiber, n.alcohol), (400, 20, 40, 12, 8, 4));
  });

  Future<void> weigh(DateTime day, double kg) => db.setWeight(kg, DateTime(day.year, day.month, day.day, 7));

  test('potraviny sa zoskupia podľa toho, čo sú', () {
    expect(
      {
        for (final n in [
          'Olivový olej',
          'Maslové sušienky',
          'Syr eidam',
          'Ražný chlieb',
          'Kuracie prsia',
          'Čokoláda',
          'Med',
        ])
          n: foodGroup(n),
      },
      {
        'Olivový olej': 'Olej, maslo a iné tuky',
        'Maslové sušienky': 'Sladké',
        'Syr eidam': 'Syr',
        'Ražný chlieb': 'Pečivo',
        'Kuracie prsia': 'Mäso a údeniny',
        'Čokoláda': 'Sladké',
        'Med': 'Sladké',
      },
    );
    expect(foodGroup('Arašidové maslo'), 'Orechy a semienka');
    expect(foodGroup('Banán'), 'Banán');
    expect(foodGroup('Polosladké víno', alcohol: true), 'Alkohol');
    for (final n in ['Medveď', 'Zemiaky', 'Paradajky', 'Cuketa', 'Tvaroh', 'Mliečna ryža']) {
      expect(foodGroup(n), n);
    }
  });

  test('rozhoduje, čo to je, nie príprava, príchuť ani príloha', () {
    const groups = {
      'Pečivo': ['Tortilla', 'Kukuričná tortilla', 'Orechový chlieb', 'Bageta so syrom', 'Syrová bageta'],
      'Olej, maslo a iné tuky': ['Ľanový olej', 'Olej z vlašských orechov', 'Sezamový olej', 'Bravčová masť', 'Maslo'],
      'Ryby a morské plody': ['Losos', 'Pečený losos', 'Tuniak v oleji', 'Zavináče', 'Rybie prsty', 'Krevety na masle'],
      'Mäso a údeniny': [
        'Kuracia pečeň',
        'Pečené kura',
        'Pečené rebrá',
        'Kačica pečená s kožou',
        'Párok',
        'Bravčové karé',
      ],
      'Sladké': ['Torta', 'Čokoládová torta', 'Cukor', 'Cukríky', 'Orechový koláč', 'Croissant maslový'],
      'Orechy a semienka': ['Ľanové semiačka', 'Mandľové maslo', 'Vlašské orechy'],
      'Syr': ['Syr v oleji', 'Vyprážaný syr', 'Bryndza'],
    };
    for (final MapEntry(key: group, value: names) in groups.entries) {
      expect({for (final n in names) n: foodGroup(n)}, {for (final n in names) n: group});
    }
    for (final n in [
      'Cukrová kukurica',
      'Kukurica z konzervy',
      'Pečené zemiaky',
      'Zemiaky pečené na masti',
      'Tortellini',
      'Pizza so syrom',
      'Jogurt s medom',
      'Čaj s medom',
      'Mandľové mlieko',
      'Bryndzové halušky',
      'Slané tyčinky',
    ]) {
      expect(foodGroup(n), n);
    }
  });

  test('každá potravina z tabuľky je v správnej skupine', () {
    final groups = <FoodGroup, List<String>>{};
    for (final f in foodTable) {
      final g = groupOf(f.name)!;
      if (g != FoodGroup.other) (groups[g] ??= []).add(f.name);
    }
    expect(groups, {
      FoodGroup.bread: ['Chlieb ražný', 'Chlieb celozrnný', 'Žemľa kaiserka'],
      FoodGroup.sweets: [
        'Croissant maslový',
        'Med',
        'Cukor',
        'Džem',
        'Čokoláda horká 70 až 85 %',
        'Čokoláda mliečna',
        'Zmrzlina vanilková',
      ],
      FoodGroup.nuts: [
        'Vlašské orechy',
        'Mandle',
        'Lieskové orechy',
        'Kešu',
        'Arašidy',
        'Arašidové maslo',
        'Slnečnicové semiačka',
        'Tekvicové semiačka',
        'Ľanové semiačka',
        'Chia semiačka',
        'Sezam',
      ],
      FoodGroup.cheese: [
        'Syr cottage',
        'Syr eidam',
        'Syr gouda',
        'Parmezán',
        'Mozzarella',
        'Syr feta',
        'Syr brie',
        'Syr krémový',
      ],
      FoodGroup.meat: [
        'Kuracie prsia pečené bez kože',
        'Kuracie stehno pečené bez kože',
        'Kuracia pečeň varená',
        'Morčacie prsia pečené',
        'Kačica pečená s kožou',
        'Bravčová panenka surová',
        'Bravčová panenka pečená',
        'Bravčové pliecko pečené',
        'Bravčový bôčik surový',
        'Slanina pečená',
        'Šunka',
        'Hovädzie mleté 20 % tuku surové',
        'Hovädzie dusené',
      ],
      FoodGroup.fish: [
        'Losos pečený',
        'Losos údený',
        'Treska pečená',
        'Pstruh pečený',
        'Tuniak vo vlastnej šťave',
        'Tuniak v oleji',
        'Sardinky v oleji',
      ],
      FoodGroup.fats: [
        'Olivový olej',
        'Slnečnicový olej',
        'Repkový olej',
        'Ľanový olej',
        'Kokosový olej',
        'Maslo',
        'Bravčová masť',
        'Majonéza',
      ],
    });
  });

  group('mimo slovenčiny', () {
    tearDown(() => I18n.use('sk', const {}));

    void german() => I18n.use('de', const {
      'Ľanový olej': 'Leinöl',
      'Olej, maslo a iné tuky': 'Öl, Butter und andere Fette',
      'Pečivo': 'Brot und Gebäck',
      'Ryby a morské plody': 'Fisch und Meeresfrüchte',
    });

    String item(String name, num kcal, Object? group) =>
        '''
      {"name": "$name", "amount": 100, "unit": "g", "state": "as_eaten", "amount_source": "user", "list_name": null,
       "per_100": {"kcal": $kcal, "protein": 1, "carbs": 1, "fat": 1}, "value_source": "estimate", "group": $group}''';

    test('skupinu určí AI a zostane aj po opakovaní jedla a zmene jazyka', () async {
      german();
      final id = await db.addMeal(DateTime(2026, 5, 27, 12), text: 'Mittagessen');
      await db.analyzeMeal(
        id,
        readPhoto: (_) async => throw StateError('bez fotky'),
        ask: (rules, _, _) async {
          expect(rules, contains('"group"'));
          return '{"items": [${[item('Weizenfladen', 300, '"bread"'), item('Vollkornbrötchen', 200, '"bread"'), item('Räucherlachs', 180, '"fish"'), item('Ofenkartoffeln', 150, '"other"'), item('Suppe', 40, '"soup"'), item('Tee', 1, null)].join(',')}]}';
        },
      );
      await db.confirmMeal(id);
      await db.confirmMeal(await db.copyMeal((await db.mealById(id))!, DateTime(2026, 5, 27, 18)));
      expect((await db.sources(ago(6), today)).map((s) => (s.name, s.kcal)), [
        ('Brot und Gebäck', 1000),
        ('Fisch und Meeresfrüchte', 360),
        ('Ofenkartoffeln', 300),
        ('Suppe', 80),
        ('Tee', 2),
      ]);
      I18n.use('sk', const {});
      expect((await db.sources(ago(6), today)).take(2).map((s) => s.name), ['Pečivo', 'Ryby a morské plody']);
    });

    test('potravina z tabuľky a slovenský zápis spred zmeny jazyka', () async {
      await eat(ago(2), 90, name: 'Tortilla');
      german();
      await eat(ago(1), 100, name: 'Leinöl');
      expect((await db.sources(ago(6), today)).map((s) => s.name), ['Öl, Butter und andere Fette', 'Brot und Gebäck']);
    });

    test('naskenovaný výrobok si skupinu pamätá', () async {
      german();
      final f = await db.saveFood(
        name: 'Gouda jung',
        per100: const Nutrients(kcal: 350, protein: 24, fat: 28),
        source: ValueSource.database,
        barcode: '3017620422003',
        group: FoodGroup.cheese,
      );
      expect(f.foodGroup, FoodGroup.cheese);
      // Oprava hodnôt bez skupiny ju nezmaže.
      await db.saveFood(id: f.id, name: f.name, per100: f.per100, source: ValueSource.packaging);
      expect((await db.ownFoods()).single.foodGroup, FoodGroup.cheese);
    });
  });

  test('príjem po dňoch: časti dňa, alkohol, uzavretie, bez nepotvrdených', () async {
    await eat(ago(1), 400, hour: 8);
    await eat(ago(1), 700);
    await eat(ago(1), 200, hour: 19, alcohol: 20);
    await eat(ago(1), 900, confirm: false);
    await eat(ago(9), 500);
    await db.setClosed(dayKey(ago(1)), closed: true);
    final d = await db.intakeByDay(ago(6), today);
    expect(d.keys, [ago(1)]);
    final one = d[ago(1)]!;
    // S nepotvrdeným jedlom je deň neúplný, aj keď je uzavretý.
    expect((one.kcal, one.alcoholG, one.closed), (1300, 20, false));
    expect(one.parts, {DayPart.breakfast: 400, DayPart.lunch: 700, DayPart.dinner: 200});
    for (final m in await db.mealsOn(dayKey(ago(1)))) {
      await db.confirmMeal(m.meal.id);
    }
    final full = (await db.intakeByDay(ago(6), today))[ago(1)]!;
    expect((full.kcal, full.closed), (2200, true));
  });

  test('najväčšie zdroje sa sčítajú po skupinách', () async {
    await eat(ago(1), 100, name: 'Olivový olej');
    await eat(ago(2), 250, name: 'Maslo');
    await eat(ago(3), 300, name: 'Koláč');
    await eat(ago(4), 150, name: 'Víno', alcohol: 20);
    expect((await db.sources(ago(6), today)).map((s) => (s.name, s.kcal)), [
      ('Olej, maslo a iné tuky', 350),
      ('Sladké', 300),
      ('Alkohol', 150),
    ]);
  });

  Future<void> walk(DateTime day, double kcal, {bool trashed = false}) => db
      .into(db.activities)
      .insert(
        ActivitiesCompanion.insert(
          at: day.millisecondsSinceEpoch,
          endAt: day.millisecondsSinceEpoch + 1,
          utcOffsetMin: 0,
          day: dayKey(day),
          kind: ActivityKind.walk,
          energyKcal: Value(kcal),
          deletedAt: Value(trashed ? 1 : null),
        ),
      );

  group('skutočná spotreba z denníka', () {
    /// Posledný deň je včera, dnešok ešte neskončil.
    Future<void> diary(int days, {int gap = 0}) async {
      for (var i = 1; i <= days; i++) {
        await weigh(ago(i), 95 + 0.05 * i);
        await eat(ago(i), 2350);
        // Skončené dni sa uzavreli samy, posledných [gap] používateľ znova otvoril.
        if (i <= gap) await db.setClosed(dayKey(ago(i)), closed: false);
      }
      await eat(today, 300);
    }

    test('T6 z databázy: 2 735 kcal', () async {
      await diary(28);
      final e = (await db.expenditureOn(today))!;
      expect(e.kcal, closeTo(2735, 0.01));
      expect((e.days, e.usable), (28, true));
      // Zmeraná spotreba už obsahuje priemerný pohyb toho obdobia, dnešok do neho nepatrí.
      await walk(ago(3), 1400);
      await walk(ago(28), 1400);
      await walk(ago(5), 999, trashed: true);
      await walk(today, 600);
      final usual = (await db.usualOn(today, today: today))!;
      expect(usual.kcal, closeTo(2735, 0.01));
      expect(usual.movement, closeTo(100, 0.01));
      expect(usual.measured!.days, 28);
      expect(await db.walkedKcal(today, today), 600);
    });

    test('T7: z desiatich dní nič', () async {
      await diary(10);
      expect(await db.expenditureOn(today), isNull);
    });

    test('16 dní je hrubý výsledok, viac než 6 týždňov sa neberie', () async {
      await diary(16);
      expect((await db.expenditureOn(today))!.usable, isFalse);
      await diary(45);
      expect((await db.expenditureOn(today))!.days, 42);
    });

    test('znova otvorený týždeň na konci výpočet zastaví', () async {
      await diary(20, gap: 7);
      expect(await db.expenditureOn(today), isNull);
    });
  });

  test('odhad potrebuje úplný profil', () async {
    expect(await db.usualOn(today, today: today), isNull);
    await weigh(ago(1), 100);
    await db.saveProfile(
      (await db.profile()).copyWith(
        sex: const Value(Sex.male),
        heightCm: const Value(180),
        birthYear: const Value(1976),
      ),
    );
    expect(await db.restingAt(DateTime(2026, 5, 28)), closeTo(1880, 0.01));
    final u = (await db.usualOn(today, today: today))!;
    expect(u.kcal, closeTo(1880 * 1.375, 0.01));
    expect(u.resting, closeTo(1880, 0.01));
    expect(u.movement, closeTo(329, 0.01));
    expect(u.measured, isNull, reason: 'nie je čo merať');
  });

  test('na Silvestra je vek ešte podľa končiaceho sa roka', () async {
    final eve = DateTime(2025, 12, 31);
    await weigh(DateTime(2025, 12, 30), 100);
    await db.saveProfile(
      (await db.profile()).copyWith(
        sex: const Value(Sex.male),
        heightCm: const Value(180),
        birthYear: const Value(1976),
      ),
    );
    expect((await db.usualOn(eve, today: eve))!.resting, closeTo(1885, 0.01));
    final newYear = DateTime(2026);
    expect((await db.usualOn(newYear, today: newYear))!.resting, closeTo(1880, 0.01));
  });

  test('deň spred meraného obdobia sa neráta z dnešnej spotreby', () async {
    // Pred štvrťrokom mesiac po 2 000 kcal pri 100 kg, posledný mesiac po 3 000 kcal pri 90 kg.
    for (var i = 1; i <= 30; i++) {
      await weigh(ago(i), 90);
      await eat(ago(i), 3000);
      await weigh(ago(i + 90), 100);
      await eat(ago(i + 90), 2000);
    }
    double kcal(UsualDay? u) => u!.kcal;
    expect(kcal(await db.usualOn(today, today: today)), closeTo(3000, 0.01));
    expect(kcal(await db.usualOn(ago(30), today: today)), closeTo(3000, 0.01));
    expect(kcal(await db.usualOn(ago(91), today: today)), closeTo(2000, 0.01));
  });

  group('zmeraný deň zostane zmeraný', () {
    /// Dni od [last] po [first] dozadu po 2 000 kcal pri 100 kg. Vzorec dáva 2 585 kcal.
    Future<void> diary(int last, int first) async {
      for (var i = last; i <= first; i++) {
        await weigh(ago(i), 100);
        await eat(ago(i), 2000);
      }
      await db.saveProfile(
        (await db.profile()).copyWith(
          sex: const Value(Sex.male),
          heightCm: const Value(180),
          birthYear: const Value(1976),
        ),
      );
    }

    Future<void> measured(int day) async {
      final u = (await db.usualOn(ago(day), today: today))!;
      expect(u.measured, isNotNull, reason: 'deň pred $day dňami');
      expect(u.kcal, closeTo(2000, 0.01));
    }

    test('aj keď sa potom prestalo zapisovať', () async {
      await diary(91, 120);
      expect(await db.expenditureOn(today), isNull);
      for (final day in [91, 100, 120]) {
        await measured(day);
      }
      // Dnes ani dávno pred denníkom nie je z čoho merať.
      expect((await db.usualOn(today, today: today))!.measured, isNull);
      expect((await db.usualOn(ago(60), today: today))!.measured, isNull);
      expect((await db.usualOn(ago(200), today: today))!.measured, isNull);
    });

    test('aj keď je po prestávke zatiaľ len hrubé meranie', () async {
      await diary(91, 120);
      await diary(1, 16);
      expect((await db.expenditureOn(today))!.usable, isFalse);
      for (final day in [91, 100, 120]) {
        await measured(day);
      }
      expect((await db.usualOn(ago(5), today: today))!.measured, isNull);
    });

    test('aj prvé dni dlhého denníka', () async {
      await diary(1, 100);
      for (final day in [1, 42, 43, 80, 95, 100]) {
        await measured(day);
      }
    });
  });

  test('váha po dňoch v poradí', () async {
    await weigh(ago(1), 98);
    await weigh(ago(3), 99);
    await weigh(ago(30), 101);
    expect(await db.measuresByDay(MeasureKind.weight, ago(6), today), {ago(3): 99, ago(1): 98});
  });
}
