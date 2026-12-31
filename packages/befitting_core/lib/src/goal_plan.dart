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

/// Nadváha pre dospelých podľa Svetovej zdravotníckej organizácie, od BMI 25.
double overweightKg(double heightCm) => 25 * pow(heightCm / 100, 2).toDouble();

/// Ako denný cieľ sedí so zmeranou spotrebou. [unset] = cieľ nie je zadaný.
enum GoalFit { unset, slow, good, fast }

/// Hodnotenie denného cieľa podľa zmeranej spotreby a návrh nového. Cieľ sama appka nikdy nezmení.
class GoalAdvice {
  const GoalAdvice(this.measured, this.fit, {this.kgPerWeek, this.pace, this.goalKcal, this.newKgPerWeek});

  final Expenditure measured;
  final GoalFit fit;

  /// Zmena váhy pri doterajšom cieli, `null` bez cieľa.
  final double? kgPerWeek;

  /// Navrhnuté tempo a cieľ, `null` = niet čo zlepšiť alebo by bol cieľ pod bezpečnou hranicou.
  final LossPace? pace;
  final double? goalKcal;
  final double? newKgPerWeek;
}

/// `null`, kým spotreba nie je spoľahlivo zmeraná alebo používateľ nechce chudnúť na zdravú váhu.
///
/// Doterajší cieľ je v poriadku medzi najmiernejším a najrýchlejším tempom. Mimo nich sa navrhne odporúčané, a ak by
/// bolo pod bezpečnou hranicou, mierne. Rozdiel menší než presnosť merania nie je dôvod na zmenu.
GoalAdvice? adviseGoal(
  Sex sex, {
  required Expenditure? measured,
  required double weightKg,
  required double heightCm,
  required double? targetKg,
  required double? goalKcal,
}) {
  if (measured == null || !measured.usable) return null;
  if (targetKg == null || targetKg >= weightKg || targetKg < underweightKg(heightCm)) return null;
  double weekly(double goal) => (goal - measured.kcal) * 7 / kcalPerKg;
  final now = goalKcal == null ? null : weekly(goalKcal);
  final loss = now == null ? null : -now / weightKg;
  final fit = switch (loss) {
    null => GoalFit.unset,
    _ when loss < LossPace.gentle.weekly => GoalFit.slow,
    _ when loss > LossPace.brisk.weekly => GoalFit.fast,
    _ => GoalFit.good,
  };
  if (fit != GoalFit.good) {
    for (final pace in [LossPace.steady, LossPace.gentle]) {
      final goal = goalForPace(pace, sex, spentKcal: measured.kcal, weightKg: weightKg);
      if (goal == null) continue;
      if (goalKcal != null && (goal - goalKcal).abs() < max(100, measured.errorKcal)) {
        return GoalAdvice(measured, GoalFit.good, kgPerWeek: now);
      }
      return GoalAdvice(measured, fit, kgPerWeek: now, pace: pace, goalKcal: goal, newKgPerWeek: weekly(goal));
    }
  }
  return GoalAdvice(measured, fit, kgPerWeek: now);
}
