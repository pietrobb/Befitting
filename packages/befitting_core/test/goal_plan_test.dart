import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

GoalPlan plan(double goal, {double weight = 100, double target = 85, double spent = 2585}) =>
    GoalPlan(weightKg: weight, targetKg: target, spentKcal: spent, goalKcal: goal, activityFactor: 1.375);

/// To isté deň po dni, bez vzorca.
int stepped(double goal, {double weight = 100, double target = 85, double spent = 2585}) {
  var (w, days) = (weight, 0);
  while ((w - target) * (weight - target) > 0) {
    w -= (spent - 10 * 1.375 * (weight - w) - goal) / kcalPerKg;
    days++;
  }
  return days;
}

void main() {
  test('dátum sedí s výpočtom deň po dni', () {
    for (final goal in [1750.0, 2050.0, 2300.0]) {
      expect(plan(goal).days, closeTo(stepped(goal), 2), reason: '$goal kcal');
    }
    expect(plan(3000, target: 105).days, closeTo(stepped(3000, target: 105), 2));
  });

  test('ľahšie telo spáli menej, preto to trvá dlhšie než pri stálom tempe', () {
    final p = plan(2050);
    expect(p.kgPerWeek, closeTo(-0.486, 0.001));
    expect(p.days, greaterThan(15 / 0.486 * 7));
  });

  test('malý deficit sa zastaví nad cieľom', () {
    final p = plan(2400);
    expect(p.days, isNull);
    expect(p.plateauKg, closeTo(86.5, 0.1));
  });

  test('príjem na úrovni spotreby alebo nad ňou k nižšej váhe nevedie', () {
    expect(plan(2585).days, isNull);
    expect(plan(2585).plateauKg, 100);
    expect(plan(2800).days, isNull);
    expect(plan(2000, target: 105).days, isNull);
  });

  test('dosiahnutý cieľ', () => expect(plan(2585, target: 100).days, 0));

  test('tempá sú podľa hmotnosti a nejdú pod bezpečnú hranicu', () {
    double? goal(LossPace p, {Sex sex = Sex.male, double spent = 2585, double weight = 100}) =>
        goalForPace(p, sex, spentKcal: spent, weightKg: weight);
    expect(LossPace.values.map(goal), [2300, 2050, 1750]);
    expect(goal(LossPace.gentle, sex: Sex.female, spent: 1650, weight: 60), 1500);
    expect(goal(LossPace.brisk, sex: Sex.female, spent: 1650, weight: 60), isNull);
    for (final p in LossPace.values) {
      expect(goalWarnings(Sex.male, goalKcal: goal(p)!, spentKcal: 2585, weightKg: 100), isEmpty);
    }
  });

  test('hranica podváhy', () => expect(underweightKg(180), closeTo(59.94, 0.01)));
}
