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
      expect(await db.walksInUsual(today, DateTime(2026, 5, 28)), closeTo(100, 0.01));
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
    expect(await db.estimatedKcal(DateTime(2026, 5, 28)), isNull);
    expect(await db.walksInUsual(today, DateTime(2026, 5, 28)), isNull);
    await weigh(ago(1), 100);
    await db.saveProfile(
      (await db.profile()).copyWith(
        sex: const Value(Sex.male),
        heightCm: const Value(180),
        birthYear: const Value(1976),
      ),
    );
    expect(await db.estimatedKcal(DateTime(2026, 5, 28)), closeTo(1880 * 1.375, 0.01));
    expect(await db.restingAt(DateTime(2026, 5, 28)), closeTo(1880, 0.01));
    expect(await db.usualKcal(today, DateTime(2026, 5, 28)), closeTo(1880 * 1.375, 0.01), reason: 'nie je čo merať');
    expect(await db.walksInUsual(today, DateTime(2026, 5, 28)), closeTo(329, 0.01));
  });

  test('váha po dňoch v poradí', () async {
    await weigh(ago(1), 98);
    await weigh(ago(3), 99);
    await weigh(ago(30), 101);
    expect(await db.measuresByDay(MeasureKind.weight, ago(6), today), {ago(3): 99, ago(1): 98});
  });
}
