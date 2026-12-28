import 'dart:math';

import 'expenditure.dart';

/// Tempo chudnutia ako podiel telesnej hmotnosti za týždeň.
enum LossPace {
  gentle(0.0025),
  steady(0.005),
  brisk(0.0075);

  const LossPace(this.weekly);

  final double weekly;
}

/// Kam vedie rovnaký denný príjem.
///
/// Ľahšie telo spáli menej, preto sa chudnutie postupne spomaľuje a váha sa ustáli na [plateauKg].
class GoalPlan {
  GoalPlan({
    required double weightKg,
    required double targetKg,
    required double spentKcal,
    required this.goalKcal,
    required double activityFactor,
  }) : kgPerWeek = (goalKcal - spentKcal) * 7 / kcalPerKg,
       plateauKg = weightKg + (goalKcal - spentKcal) / (_kcalPerBodyKg * activityFactor),
       days = _days(weightKg, targetKg, goalKcal - spentKcal, _kcalPerBodyKg * activityFactor);

  /// O koľko klesne pokojová spotreba s každým kilogramom, z Mifflinovho vzorca.
  static const _kcalPerBodyKg = 10.0;

  final double goalKcal;

  /// Zmena váhy na začiatku, pri chudnutí záporná.
  final double kgPerWeek;
  final double plateauKg;

  /// Dni do cieľovej váhy, `null` ak sa k nej pri tomto príjme nedá dostať.
  final int? days;

  static int? _days(double weight, double target, double surplus, double slope) {
    if (weight == target) return 0;
    final all = surplus / slope;
    final part = all == 0 ? double.infinity : (target - weight) / all;
    if (part < 0 || part >= 1) return null;
    return (-kcalPerKg / slope * log(1 - part)).ceil();
  }
}

/// Denný príjem pre zvolené tempo zaokrúhlený na 50 kcal, `null` ak by bol pod bezpečnou hranicou.
double? goalForPace(LossPace pace, Sex sex, {required double spentKcal, required double weightKg}) {
  final goal = ((spentKcal - pace.weekly * weightKg * kcalPerKg / 7) / 50).round() * 50.0;
  return goal < lowIntakeKcal(sex) ? null : goal;
}

/// Hranica podváhy pre dospelých podľa Svetovej zdravotníckej organizácie, BMI 18,5.
double underweightKg(double heightCm) => 18.5 * pow(heightCm / 100, 2);
