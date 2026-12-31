import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

final start = DateTime.utc(2026, 3, 1);
DateTime day(int i) => start.add(Duration(days: i));

Map<DateTime, double> each(int days, double Function(int i) f) => {for (var i = 0; i < days; i++) day(i): f(i)};

Expenditure? measure(
  int days, {
  double Function(int i)? weight,
  bool Function(int i)? closed,
  bool Function(int i)? weighed,
  int skipDays = 0,
}) => measuredExpenditure(
  from: day(0),
  to: day(days - 1),
  intake: each(days, (_) => 2350)..removeWhere((d, _) => !(closed?.call(d.difference(start).inDays) ?? true)),
  weights: each(days, weight ?? (i) => 98 - 0.05 * i)
    ..removeWhere((d, _) => !(weighed?.call(d.difference(start).inDays) ?? true)),
  skipDays: skipDays,
);

void main() {
  test('T6 skutočná spotreba: 28 dní, 2 350 kcal, pokles 0,05 kg denne', () {
    final e = measure(28)!;
    expect(e.kcal, closeTo(2735, 0.01));
    expect(e.usable, isTrue);
    expect(e.low, lessThan(2735));
    expect(e.high, greaterThan(2735));
  });

  test('T7 málo dát: 10 dní sa nezobrazí', () => expect(measure(10), isNull));

  test('hranice 14 a 28 dní', () {
    expect(measure(13), isNull);
    expect(measure(14)!.usable, isFalse);
    expect(measure(27)!.usable, isFalse);
    expect(measure(28)!.usable, isTrue);
  });

  test('neistota podľa tabuľky v špecifikácii', () {
    for (final (days, kcal) in [(14, 357), (21, 194), (28, 126), (42, 69)]) {
      expect(measure(days)!.errorKcal, closeTo(kcal, 1), reason: '$days dní');
    }
  });

  test('rozkolísaná váha neistotu zväčší', () {
    final r = Random(1);
    final e = measure(28, weight: (i) => 98 + (r.nextDouble() - 0.5) * 8)!;
    expect(e.errorKcal, greaterThan(250));
  });

  test('treba aspoň 80 % uzavretých dní', () {
    expect(measure(20, closed: (i) => i >= 4), isNotNull);
    expect(measure(20, closed: (i) => i >= 5), isNull);
  });

  test('treba aspoň 10 vážení', () {
    expect(measure(28, weighed: (i) => i < 10), isNotNull);
    expect(measure(28, weighed: (i) => i < 9), isNull);
  });

  test('neuzavretý deň neznižuje priemerný príjem', () {
    expect(measure(28, closed: (i) => i.isEven || i > 8)!.kcal, closeTo(2735, 0.01));
  });

  test('prvý týždeň so stratou vody sa dá vynechať', () {
    double water(int i) => 98 - 0.05 * i - (i < 7 ? 0.4 * i : 2.8);
    expect(measure(35, weight: water)!.kcal, greaterThan(2900));
    expect(measure(35, weight: water, skipDays: 7)!.kcal, closeTo(2735, 0.01));
    expect(measure(20, skipDays: 7), isNull);
  });

  test('údaje mimo obdobia sa nerátajú', () {
    final e = measuredExpenditure(
      from: day(0),
      to: day(27),
      intake: each(60, (i) => i < 28 ? 2350 : 9000),
      weights: each(60, (i) => i < 28 ? 98 - 0.05 * i : 150),
    );
    expect(e!.kcal, closeTo(2735, 0.01));
  });

  test('trend váhy je priemer za posledných 7 dní', () {
    final t = weightTrend({...each(10, (i) => 90.0 + i), day(30): 80});
    expect(t[day(0)], 90);
    expect(t[day(9)], 96);
    expect(t[day(30)], 80);
    expect(t.keys.toList(), [for (var i = 0; i < 10; i++) day(i), day(30)]);
  });

  test('pokojová spotreba podľa Mifflina a St Jeora', () {
    expect(restingKcal(Sex.male, weightKg: 100, heightCm: 180, age: 50), 1880);
    expect(restingKcal(Sex.female, weightKg: 70, heightCm: 165, age: 40), closeTo(1370.25, 0.001));
  });

  UsualDay usual(double factor) => UsualDay.estimated(resting: 1880, activityFactor: factor);
  UsualDay measured(double kcal, {required double movement}) => UsualDay.measured(
    Expenditure(kcal: kcal, errorKcal: 100, days: 28, to: day(28)),
    resting: 1880,
    movement: movement,
  );

  test('výdaj dňa: prechádzka sa neráta dvakrát', () {
    DayEnergy on(double factor, double movement) => DayEnergy(usual(factor), resting: 1880, movement: movement);
    final e = on(1.375, 312.4);
    expect((e.resting, e.everyday, e.movement, e.spent), (1880, 376, 312, 1880 + 376 + 312));
    expect(on(1.2, 312.4).spent, e.spent);
    for (final factor in [1.55, 1.725]) {
      final whole = (1880 * factor).round();
      final included = (1880 * (factor - 1.2)).round();
      expect(on(factor, 0).spent, whole, reason: 'na nohách je aj bez zaznamenanej chôdze');
      expect(on(factor, 312.4).spent, whole);
      expect(on(factor, included + 100).spent, whole + 100);
    }
  });

  test('výdaj dňa zo zmeranej spotreby', () {
    final u = measured(2735, movement: 100);
    DayEnergy on(double movement) => DayEnergy(u, resting: 1880, movement: movement);
    expect((on(0).spent, on(100).spent, on(400).spent), (2635, 2735, 3035));
    // Zmeraná nižšia než pokojová zo vzorca: platí zmeraná a nič nie je záporné.
    final low = DayEnergy(measured(1700, movement: 50), resting: 1880, movement: 50);
    expect((low.resting, low.everyday, low.spent), (1650, 0, 1700));
  });

  DayGoal goalOf(double goal, UsualDay? usual, double movement, {Sex? sex = Sex.male}) =>
      DayGoal(goal, usual: usual, sex: sex, movement: movement);

  test('kto zje cieľ dňa, má presne nastavený deficit aj v deň bez pohybu', () {
    const goal = 2300.0;
    for (final u in [
      for (final f in [1.2, 1.375, 1.55, 1.725]) usual(f),
      measured(2735.4, movement: 99.6),
    ]) {
      for (final movement in [0.0, 50.0, 312.4, 700.0, 1500.0]) {
        final e = DayEnergy(u, resting: 1880, movement: movement);
        expect(e.spent - goalOf(goal, u, movement).kcal, u.kcal.round() - goal, reason: '${u.kcal} $movement');
      }
    }
  });

  test('cieľ dňa: sedavý základ a k nemu celý pohyb', () {
    (int, int, int) parts(DayGoal g) => (g.base, g.added, g.covered);
    expect(parts(goalOf(2100, usual(1.375), 0)), (1771, 0, 0));
    expect(parts(goalOf(2100, usual(1.375), 378)), (1771, 378, 0));
    expect(parts(goalOf(2100, usual(1.2), 378)), (2100, 378, 0));
    // Na nohách je aj bez zaznamenanej chôdze, zvyšuje až to, čo je navyše.
    expect(parts(goalOf(2100, usual(1.55), 200)), (2100, 0, 658));
    expect(parts(goalOf(2100, usual(1.55), 700)), (2100, 42, 658));
    expect(parts(goalOf(2100, null, 700)), (2100, 0, 0));
  });

  test('cieľ dňa bez pohybu neklesne pod bezpečný príjem', () {
    final u = usual(1.375);
    expect(goalOf(1700, u, 0).kcal, 1500);
    expect(goalOf(1700, u, 100).kcal, 1500);
    expect(goalOf(1700, u, 329).kcal, 1700, reason: 'pri bežnom pohybe platí nastavený cieľ');
    expect(goalOf(1300, u, 0, sex: Sex.female).kcal, 1200);
    expect(goalOf(1400, u, 0).kcal, 1400, reason: 'vlastný nižší cieľ sa nezvyšuje');
  });

  group('upozornenie na cieľ', () {
    Set<GoalWarning> warn(Sex sex, double goal, {double spent = 2500, double weight = 100}) =>
        goalWarnings(sex, goalKcal: goal, spentKcal: spent, weightKg: weight);

    test('nízky príjem', () {
      expect(warn(Sex.male, 1499), {GoalWarning.lowIntake});
      expect(warn(Sex.male, 1500), isEmpty);
      expect(warn(Sex.female, 1199, spent: 1900), {GoalWarning.lowIntake});
      expect(warn(Sex.female, 1200, spent: 1900), isEmpty);
    });

    test('tempo nad 1 % hmotnosti týždenne', () {
      expect(warn(Sex.male, 1700, spent: 2850), {GoalWarning.fastLoss});
      expect(warn(Sex.male, 1700, spent: 2750), isEmpty);
    });
  });
}
