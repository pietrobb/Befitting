import 'dart:math';

import '../effort.dart';
import '../goal_plan.dart';
import 'database.dart';
import 'stats.dart';
import 'tables.dart';

/// Dĺžka porovnávaného obdobia. Sú to celé týždne, aby sa víkendy rátali rovnako.
enum ReviewSpan {
  week(1),
  month(4);

  const ReviewSpan(this.weeks);

  final int weeks;
  int get days => 7 * weeks;

  /// Pondelok posledného skončeného obdobia, [back] = o koľko období skôr.
  DateTime startBefore(DateTime today, {int back = 0}) =>
      Period.week.startOf(today).subtract(Duration(days: days * (back + 1)));
}

/// Priemery jedného obdobia. `null` = nie je z čoho rátať, nie nula.
class PeriodReview {
  const PeriodReview({
    required this.from,
    required this.days,
    required this.closedDays,
    required this.weighings,
    this.kcal,
    this.proteinG,
    this.alcoholPerWeek,
    this.weightKg,
    this.waistCm,
  });

  final DateTime from;
  final int days;
  final int closedDays;
  final int weighings;

  /// Denný priemer uzavretých dní.
  final double? kcal;
  final double? proteinG;
  final double? alcoholPerWeek;

  /// Priemer dní s vážením.
  final double? weightKg;
  final double? waistCm;

  DateTime get to => from.add(Duration(days: days - 1));

  /// Zmena priemernej váhy oproti obdobiu [before] je v rámci denného kolísania 0,7 kg.
  bool sameWeightAs(PeriodReview before) =>
      (weightKg! - before.weightKg!).abs() < 1.4 * sqrt(1 / weighings + 1 / before.weighings);
}

extension ReviewDb on BefittingDb {
  Future<PeriodReview> review(DateTime from, int days, {required DateTime today}) async {
    final to = from.add(Duration(days: days - 1));
    double? mean(Iterable<double> v) => v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
    final closed = [
      for (final MapEntry(:key, :value) in (await intakeByDay(from, today)).entries)
        if (value.closed && !key.isAfter(to)) value,
    ];
    final alcohol = mean(closed.map((d) => d.alcoholG));
    final weights = await measuresByDay(MeasureKind.weight, from, to);
    return PeriodReview(
      from: from,
      days: days,
      closedDays: closed.length,
      weighings: weights.length,
      kcal: mean(closed.map((d) => d.kcal)),
      proteinG: mean(closed.map((d) => d.nutrients.protein)),
      alcoholPerWeek: alcohol == null ? null : 7 * alcohol,
      weightKg: mean(weights.values),
      waistCm: mean((await measuresByDay(MeasureKind.waist, from, to)).values),
    );
  }

  Future<GoalAdvice?> goalAdvice(DateTime today) async {
    final p = await profile();
    final weight = await weightAt(DateTime(today.year, today.month, today.day + 1, 4).millisecondsSinceEpoch);
    if (p.sex == null || p.heightCm == null || weight == null) return null;
    return adviseGoal(
      p.sex!,
      measured: await expenditureOn(today),
      weightKg: weight,
      heightCm: p.heightCm!,
      targetKg: p.targetWeightKg,
      goalKcal: p.goalKcal,
    );
  }
}
