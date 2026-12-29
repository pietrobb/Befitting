import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

/// Utorok.
final today = DateTime.utc(2026, 5, 26);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('obdobie sú skončené celé týždne od pondelka', () {
    expect(ReviewSpan.week.startBefore(today), DateTime.utc(2026, 5, 18));
    expect(ReviewSpan.week.startBefore(today, back: 1), DateTime.utc(2026, 5, 11));
    expect(ReviewSpan.month.startBefore(today), DateTime.utc(2026, 4, 27));
    // V nedeľu sa jej týždeň ešte neskončil, v pondelok už áno.
    expect(ReviewSpan.week.startBefore(DateTime.utc(2026, 5, 24)), DateTime.utc(2026, 5, 11));
    expect(ReviewSpan.week.startBefore(DateTime.utc(2026, 5, 25)), DateTime.utc(2026, 5, 18));
  });

  group('prehľad z databázy', () {
    late BefittingDb db;
    setUp(() => db = BefittingDb(NativeDatabase.memory()));
    tearDown(() => db.close());

    Future<void> eat(DateTime d, double kcal, {double alcohol = 0}) async {
      final id = await db.addMeal(DateTime(d.year, d.month, d.day, 12), status: MealStatus.toConfirm);
      await db.addItem(
        id,
        FoodDraft(
          name: 'x',
          amount: 100,
          per100: Nutrients(kcal: kcal, protein: kcal / 20, alcohol: alcohol),
          source: ValueSource.table,
        ),
      );
      await db.confirmMeal(id);
    }

    test('priemery len z uzavretých dní a len z obdobia', () async {
      final from = ReviewSpan.week.startBefore(today);
      DateTime day(int i) => from.add(Duration(days: i));
      await eat(day(-1), 9000);
      await eat(day(7), 9000);
      await eat(day(0), 2000, alcohol: 30);
      await eat(day(6), 2400);
      await eat(day(3), 500);
      await db.setClosed(dayKey(day(3)), closed: false);
      for (final (i, kg) in [(-1, 99.0), (0, 91.0), (6, 90.0), (7, 80.0)]) {
        final d = day(i);
        await db.setWeight(kg, DateTime(d.year, d.month, d.day, 7));
      }
      final r = await db.review(from, 7, today: today);
      expect((r.closedDays, r.kcal, r.proteinG, r.alcoholPerWeek), (2, 2200, 110, 105));
      expect((r.weighings, r.weightKg, r.waistCm, r.to), (2, 90.5, null, day(6)));
    });

    test('prázdne obdobie nemá nuly', () async {
      final r = await db.review(ReviewSpan.month.startBefore(today), 28, today: today);
      expect((r.kcal, r.proteinG, r.alcoholPerWeek, r.weightKg, r.closedDays), (null, null, null, null, 0));
      expect(await db.goalAdvice(today), isNull);
    });
  });

  test('rozdiel váhy v rámci kolísania', () {
    PeriodReview of(double kg, int n) => PeriodReview(from: today, days: 7, closedDays: 7, weighings: n, weightKg: kg);
    expect(of(90, 7).sameWeightAs(of(90.7, 7)), isTrue);
    expect(of(90, 7).sameWeightAs(of(90.8, 7)), isFalse);
    expect(of(90, 1).sameWeightAs(of(91.5, 1)), isTrue);
  });

  group('návrh cieľa zo zmeranej spotreby', () {
    GoalAdvice? advise({
      double spent = 2500,
      int days = 28,
      double error = 126,
      double weight = 100,
      double? target = 85,
      double? goal,
      Sex sex = Sex.male,
    }) => adviseGoal(
      sex,
      measured: Expenditure(kcal: spent, errorKcal: error, days: days, to: today),
      weightKg: weight,
      heightCm: 180,
      targetKg: target,
      goalKcal: goal,
    );

    test('rozumné tempo sa nemení', () {
      for (final goal in [1700.0, 1950.0, 2200.0]) {
        final a = advise(goal: goal)!;
        expect((a.fit, a.goalKcal), (GoalFit.good, null), reason: '$goal');
      }
      expect(advise(goal: 1950)!.kgPerWeek, closeTo(-0.5, 0.001));
    });

    test('cieľ, pri ktorom sa nechudne, a cieľ priveľmi prísny', () {
      final slow = advise(goal: 2450)!;
      expect((slow.fit, slow.pace, slow.goalKcal), (GoalFit.slow, LossPace.steady, 1950));
      expect(slow.newKgPerWeek, closeTo(-0.5, 0.001));
      expect(advise(goal: 2700)!.kgPerWeek, greaterThan(0));
      final fast = advise(goal: 1500)!;
      expect((fast.fit, fast.goalKcal), (GoalFit.fast, 1950));
      final unset = advise()!;
      expect((unset.fit, unset.kgPerWeek, unset.goalKcal), (GoalFit.unset, null, 1950));
    });

    test('pod bezpečnú hranicu sa nenavrhuje', () {
      // Primerané tempo by bolo 1 450 kcal, mierne 1 725, zaokrúhlené 1 750.
      final gentle = advise(spent: 2000, goal: 2100)!;
      expect((gentle.pace, gentle.goalKcal), (LossPace.gentle, 1750));
      final none = advise(spent: 1700, goal: 1700)!;
      expect((none.fit, none.goalKcal), (GoalFit.slow, null));
    });

    test('rozdiel v rámci presnosti merania nie je dôvod na zmenu', () {
      expect(advise(spent: 1800, goal: 1650, weight: 90)!.goalKcal, isNull);
      expect(advise(spent: 1800, goal: 1650, weight: 90)!.fit, GoalFit.good);
    });

    test('bez spoľahlivého merania a bez chudnutia sa neradí', () {
      expect(advise(days: 27, goal: 2450), isNull);
      expect(advise(target: null, goal: 2450), isNull);
      expect(advise(target: 105, goal: 2450), isNull);
      expect(advise(target: 55, goal: 2450), isNull, reason: 'podváha');
    });
  });
}
