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

  test('výdaj dňa: prechádzka sa neráta dvakrát', () {
    DayEnergy day(double factor) => DayEnergy(resting: 1880, activityFactor: factor, movement: 312.4);
    expect((day(1.375).everyday, day(1.375).movement, day(1.375).spent), (376, 312, 1880 + 376 + 312));
    expect(day(1.2).spent, day(1.375).spent);
    expect(day(1.55).everyday, 1034);
  });

  test('cieľ dňa zvýši len pohyb navyše a nikdy ho nezníži', () {
    expect(goalBonus(movement: 700, included: 1880 * walksInFactor(1.375)), 700 - 329);
    expect(goalBonus(movement: 700, included: 1880 * walksInFactor(1.2)), 700);
    expect(goalBonus(movement: 200, included: 329), 0);
    expect(goalBonus(movement: 700, included: null), 0);
    // Kto zje zvýšený cieľ, má presne nastavený deficit.
    final e = DayEnergy(resting: 1880, activityFactor: 1.375, movement: 700);
    expect(e.spent - (2000 + 371), 1880 * 1.375 - 2000);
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
