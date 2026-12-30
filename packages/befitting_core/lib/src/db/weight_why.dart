import 'dart:math';

import '../expenditure.dart';
import 'database.dart';
import 'stats.dart';
import 'tables.dart';

enum WeightState { falling, standing, rising }

/// Dôvod, ktorý vidno v údajoch, s číslami, z ktorých vznikol.
sealed class WeightReason {
  const WeightReason();
}

/// Priemerný príjem uzavretých dní a spotreba, ktorá k nemu z váhy vychádza.
class IntakeReason extends WeightReason {
  const IntakeReason(this.eaten, this.spent, {this.goal});

  final double eaten;
  final Expenditure spent;

  /// Priemerný denný cieľ aj s pridaným pohybom, len ak ho príjem citeľne presahuje.
  final double? goal;
}

/// Vzorec čaká výrazne vyššiu spotrebu, než vychádza z denníka a váhy.
class FormulaReason extends WeightReason {
  const FormulaReason({required this.formula, required this.measured});

  final double formula;
  final double measured;
}

class OpenDaysReason extends WeightReason {
  const OpenDaysReason(this.open, this.days);

  final int open;
  final int days;
}

/// Uzavreté dni, v ktorých je zapísaná menej než polovica bežného príjmu.
class LowDaysReason extends WeightReason {
  const LowDaysReason(this.days, {required this.eatenWithout});

  final List<DateTime> days;
  final double eatenWithout;
}

/// Denná soľ v troch dňoch pred posledným vážením a v dňoch pred nimi.
class SaltReason extends WeightReason {
  const SaltReason({required this.recent, required this.before});

  final double recent;
  final double before;
}

class AlcoholReason extends WeightReason {
  const AlcoholReason({required this.kcalPerDay, required this.gramsPerWeek});

  final double kcalPerDay;
  final double gramsPerWeek;
}

/// Zaznamenaný pohyb v kcal denne v prvej a druhej polovici obdobia.
class MovementReason extends WeightReason {
  const MovementReason({required this.before, required this.after});

  final double before;
  final double after;
}

/// Pás sa zmenšil, aj keď váha neklesla.
class WaistReason extends WeightReason {
  const WaistReason(this.cm);

  final double cm;
}

/// Na čo údaje nestačia.
sealed class WeightUnknown {
  const WeightUnknown();
}

class FewClosedDays extends WeightUnknown {
  const FewClosedDays(this.closed, this.days);

  final int closed;
  final int days;
}

class SaltUnknown extends WeightUnknown {
  const SaltUnknown(this.knownShare);

  /// Podiel kalórií, pri ktorých je soľ známa.
  final double knownShare;
}

/// Prečo sa váha za posledné štyri týždne hýbe alebo stojí.
class WeightWhy {
  const WeightWhy.notYet(this.weighings) : days = 0, kg = 0, errorKg = 0, reasons = const [], unknowns = const [];

  const WeightWhy({
    required this.weighings,
    required this.days,
    required this.kg,
    required this.errorKg,
    required this.reasons,
    required this.unknowns,
  });

  final int weighings;

  /// Dĺžka obdobia, 0 = na vysvetlenie je málo vážení.
  final int days;

  /// Zmena váhy za obdobie z priamky cez všetky váženia, nie z prvého a posledného.
  final double kg;

  /// Dve štandardné odchýlky. Menšia zmena sa nedá odlíšiť od bežného kolísania.
  final double errorKg;
  final List<WeightReason> reasons;
  final List<WeightUnknown> unknowns;

  bool get enough => days > 0;

  WeightState get state => kg.abs() <= errorKg
      ? WeightState.standing
      : kg < 0
      ? WeightState.falling
      : WeightState.rising;
}

double _mean(Iterable<double> v) => v.fold(0.0, (a, b) => a + b) / v.length;

/// [weights] a [intake] môžu obsahovať aj dnešok, hodnotia sa len skončené dni. [formula] je spotreba zo vzorca pri
/// priemernom zaznamenanom pohybe [movement], [goal] cieľ dňa so zadaným pohybom.
WeightWhy explainWeight({
  required DateTime today,
  required Map<DateTime, double> weights,
  required Map<DateTime, DayIntake> intake,
  Map<DateTime, double> movement = const {},
  Map<DateTime, double> waist = const {},
  double Function(double movement)? formula,
  double Function(double movement)? goal,
}) {
  final to = today.subtract(const Duration(days: 1));
  final earliest = to.subtract(const Duration(days: 27));
  final weighed = {
    for (final MapEntry(:key, :value) in weights.entries)
      if (!key.isBefore(earliest) && !key.isAfter(to)) key: value,
  };
  final weighDays = weighed.keys.toList()..sort();
  if (weighDays.length < 10 || to.difference(weighDays.last).inDays >= 7) return WeightWhy.notYet(weighDays.length);
  final from = weighDays.first;
  final days = to.difference(from).inDays + 1;
  if (days < 14) return WeightWhy.notYet(weighDays.length);

  final line = weightLine(from, weighed);
  final kg = line.slope * (days - 1);
  final errorKg = 2 * line.error * (days - 1);
  final fell = kg < -errorKg;

  final all = [for (var i = 0; i < days; i++) from.add(Duration(days: i))];
  final closed = {
    for (final d in all)
      if (intake[d]?.closed ?? false) d: intake[d]!,
  };
  final eaten = {for (final MapEntry(:key, :value) in closed.entries) key: value.kcal};
  double moved(DateTime d) => movement[d] ?? 0;

  final reasons = <WeightReason>[];
  final unknowns = <WeightUnknown>[];

  final spent = measuredExpenditure(from: from, to: to, intake: eaten, weights: weighed);
  if (spent == null) {
    unknowns.add(FewClosedDays(closed.length, days));
  } else {
    final mean = _mean(eaten.values);
    final aim = goal == null ? null : _mean(all.map((d) => goal(moved(d))));
    reasons.add(IntakeReason(mean, spent, goal: aim != null && mean - aim >= 100 ? aim : null));
    if (formula != null) {
      final expected = formula(_mean(all.map(moved)));
      if (expected - spent.kcal > max(0.1 * expected, 2 * spent.errorKcal)) {
        reasons.add(FormulaReason(formula: expected, measured: spent.kcal));
      }
    }
  }

  if (eaten.length >= 7) {
    final usual = (eaten.values.toList()..sort())[eaten.length ~/ 2];
    final low = [
      for (final MapEntry(:key, :value) in eaten.entries)
        if (value < usual / 2) key,
    ];
    if (low.isNotEmpty) {
      final rest = [
        for (final MapEntry(:key, :value) in eaten.entries)
          if (!low.contains(key)) value,
      ];
      reasons.add(LowDaysReason(low, eatenWithout: _mean(rest)));
    }
  }
  final open = days - closed.length;
  if (spent != null && open * 10 >= days) reasons.add(OpenDaysReason(open, days));

  // Soľ zadrží vodu na pár dní, rozhodujú preto posledné tri dni pred posledným vážením, aj dnešným.
  final last = weights.keys.where((d) => !d.isAfter(today)).reduce((a, b) => a.isAfter(b) ? a : b);
  final recent = <double>[], before = <double>[];
  for (final d in {...all, to}) {
    final i = intake[d];
    if (i == null || i.kcal == 0 || i.saltedKcal < 0.8 * i.kcal || !d.isBefore(last)) continue;
    (last.difference(d).inDays <= 3 ? recent : before).add(i.saltG);
  }
  if (recent.length >= 2 && before.length >= 5) {
    final (now, then) = (_mean(recent), _mean(before));
    if (now >= then + 2 && now >= 1.3 * then) reasons.add(SaltReason(recent: now, before: then));
  } else if (closed.isNotEmpty) {
    final kcal = closed.values.fold(0.0, (s, i) => s + i.kcal);
    final known = closed.values.fold(0.0, (s, i) => s + i.saltedKcal);
    if (known < 0.8 * kcal) unknowns.add(SaltUnknown(known / kcal));
  }

  if (closed.isNotEmpty) {
    final grams = _mean(closed.values.map((i) => i.alcoholG));
    if (7 * grams >= 50) reasons.add(AlcoholReason(kcalPerDay: 7 * grams, gramsPerWeek: 7 * grams));
  }

  final half = days ~/ 2;
  final (early, late) = (_mean(all.take(half).map(moved)), _mean(all.skip(days - half).map(moved)));
  if ((late - early).abs() >= max(50, 0.25 * max(early, late))) {
    reasons.add(MovementReason(before: early, after: late));
  }

  final measured = [
    for (final d in all)
      if (waist.containsKey(d)) d,
  ];
  if (!fell && measured.length > 1 && measured.last.difference(measured.first).inDays >= 14) {
    final cm = waist[measured.first]! - waist[measured.last]!;
    if (cm >= 1) reasons.add(WaistReason(cm));
  }

  return WeightWhy(
    weighings: weighDays.length,
    days: days,
    kg: kg,
    errorKg: errorKg,
    reasons: reasons,
    unknowns: unknowns,
  );
}

extension WeightWhyDb on BefittingDb {
  Future<WeightWhy> weightWhy(DateTime today) async {
    final from = today.subtract(const Duration(days: 28));
    final p = await profile();
    final resting = await restingAt(DateTime(today.year, today.month, today.day, 12));
    final usual = await usualOn(today, today: today);
    return explainWeight(
      today: today,
      weights: await measuresByDay(MeasureKind.weight, from, today),
      intake: await intakeByDay(from, today),
      movement: await walkedByDay(from, today),
      waist: await measuresByDay(MeasureKind.waist, from, today),
      formula: resting == null
          ? null
          : (movement) => DayEnergy(
              UsualDay.estimated(resting: resting, activityFactor: p.activityFactor),
              resting: resting,
              movement: movement,
            ).spent.toDouble(),
      goal: p.goalKcal == null
          ? null
          : (movement) => DayGoal(p.goalKcal!, usual: usual, sex: p.sex, movement: movement).kcal.toDouble(),
    );
  }
}
