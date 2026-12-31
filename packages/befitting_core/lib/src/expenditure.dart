import 'dart:math';

/// Energia kilogramu telesnej hmotnosti, zaužívané priblíženie.
const kcalPerKg = 7700.0;

/// Pohlavie na výpočet pokojovej spotreby.
enum Sex { male, female }

enum GoalWarning { lowIntake, fastLoss }

/// Skutočná denná spotreba. Vždy sa ukazuje ako rozsah od [low] do [high].
class Expenditure {
  const Expenditure({required this.kcal, required this.errorKcal, required this.days, required this.to});

  final double kcal;

  /// Jedna štandardná odchýlka, bez chýb v zápise jedla.
  final double errorKcal;
  final int days;

  /// Posledný deň obdobia.
  final DateTime to;

  double get low => kcal - errorKcal;
  double get high => kcal + errorKcal;

  /// Od 28 dní je výsledok použiteľný, dovtedy len hrubý.
  bool get usable => days >= 28;
}

/// Priamka cez váženia od [start]: zmena v kg za deň a jej štandardná odchýlka. Treba aspoň tri dni s vážením.
({double slope, double error}) weightLine(DateTime start, Map<DateTime, double> weights) {
  final points = [
    for (final MapEntry(:key, :value) in weights.entries) (x: key.difference(start).inDays.toDouble(), y: value),
  ];
  final n = points.length;
  final mx = points.fold(0.0, (s, p) => s + p.x) / n;
  final my = points.fold(0.0, (s, p) => s + p.y) / n;
  final sxx = points.fold(0.0, (s, p) => s + pow(p.x - mx, 2));
  final slope = points.fold(0.0, (s, p) => s + (p.x - mx) * (p.y - my)) / sxx;
  final residuals = points.fold(0.0, (s, p) => s + pow(p.y - my - slope * (p.x - mx), 2));
  // Pod bežné denné kolísanie 0,7 kg neklesne: pokojná séria vážení je skôr náhoda než presnosť.
  final sigma = max(0.7, sqrt(residuals / (n - 2)));
  return (slope: slope, error: sigma / sqrt(sxx));
}

/// Spotreba z príjmu a zmeny váhy za dni [from] až [to] vrátane, `null` pri nedostatku údajov.
///
/// [intake] obsahuje len uzavreté dni, [weights] priemernú váhu dňa. [skipDays] vynechá začiatok
/// po väčšej zmene stravy, keď ubúda najmä voda.
Expenditure? measuredExpenditure({
  required DateTime from,
  required DateTime to,
  required Map<DateTime, double> intake,
  required Map<DateTime, double> weights,
  int skipDays = 0,
}) {
  final start = from.add(Duration(days: skipDays));
  final days = to.difference(start).inDays + 1;
  bool inside(DateTime d) => !d.isBefore(start) && !d.isAfter(to);
  final eaten = [
    for (final e in intake.entries)
      if (inside(e.key)) e.value,
  ];
  final weighed = {
    for (final e in weights.entries)
      if (inside(e.key)) e.key: e.value,
  };
  if (days < 14 || eaten.length < 0.8 * days || weighed.length < 10) return null;

  final line = weightLine(start, weighed);
  return Expenditure(
    kcal: eaten.reduce((a, b) => a + b) / eaten.length - kcalPerKg * line.slope,
    errorKcal: kcalPerKg * line.error,
    days: days,
    to: to,
  );
}

/// Spotreba z najdlhšieho obdobia do [to], najviac 6 týždňov, na ktoré je dosť údajov.
///
/// Dlhšie obdobie je presnejšie, ale spotreba spred pol roka už nemusí platiť.
Expenditure? recentExpenditure({
  required DateTime to,
  required Map<DateTime, double> intake,
  required Map<DateTime, double> weights,
}) {
  for (var days = 42; days >= 14; days--) {
    final from = to.subtract(Duration(days: days - 1));
    // Bez záznamov na začiatku by sa obdobie len tvárilo ako dlhé.
    if (!intake.containsKey(from) && !weights.containsKey(from)) continue;
    final e = measuredExpenditure(from: from, to: to, intake: intake, weights: weights);
    if (e != null) return e;
  }
  return null;
}

/// Kĺzavý priemer za posledných 7 dní pre každý deň s vážením, zoradený podľa dňa.
Map<DateTime, double> weightTrend(Map<DateTime, double> weights) {
  final days = weights.keys.toList()..sort();
  return {
    for (final d in days)
      d: () {
        final week = days.where((o) => !o.isAfter(d) && d.difference(o).inDays < 7);
        return week.fold(0.0, (s, o) => s + weights[o]!) / week.length;
      }(),
  };
}

/// Pokojová spotreba podľa Mifflina a St Jeora v kcal za deň.
double restingKcal(Sex sex, {required double weightKg, required double heightCm, required int age}) =>
    10 * weightKg + 6.25 * heightCm - 5 * age + (sex == Sex.male ? 5 : -161);

/// Bežná denná spotreba. Vychádza z nej výdaj dňa, nastavený deficit aj zvýšenie cieľa, aby si neprotirečili.
class UsualDay {
  /// Zo vzorca, kým nie je dosť údajov na meranie.
  const UsualDay.estimated({required double this.resting, required double activityFactor})
    : kcal = resting * activityFactor,
      movement = activityFactor > _sitting ? resting * (activityFactor - _sitting) : 0,
      measured = null,
      _onFeet = activityFactor > _dailyWalk;

  /// Z denníka. [movement] je priemerný zaznamenaný pohyb toho istého obdobia.
  UsualDay.measured(Expenditure this.measured, {required this.resting, required this.movement})
    : kcal = measured.kcal,
      _onFeet = false;

  /// Koeficient dňa posediačky a dňa posediačky s prechádzkou.
  static const _sitting = 1.2, _dailyWalk = 1.375;

  final double kcal;

  /// Spotreba, aj keby človek celý deň ležal. `null` pri neúplnom profile.
  final double? resting;

  /// Koľko pohybu je už v [kcal], a teda aj v dennom cieli.
  final double movement;

  /// `null` = [kcal] je zo vzorca.
  final Expenditure? measured;

  /// Kto je na nohách v práci alebo doma, vydá [movement] aj v deň bez zaznamenanej chôdze.
  final bool _onFeet;
}

/// Výdaj jedného celého dňa. Časti sú v celých kcal, aby súčet na obrazovke sedel.
class DayEnergy {
  const DayEnergy._(this.resting, this.everyday, this.movement);

  /// [movement] je energia zaznamenaného pohybu navyše oproti pokoju, [resting] pokojová spotreba.
  ///
  /// Bežný pohyb, ktorý už v spotrebe je, nahradí zaznamenaný, aby sa nerátal dvakrát.
  factory DayEnergy(UsualDay usual, {required double resting, required double movement}) {
    final (moved, included) = (movement.round(), usual.movement.round());
    final still = usual.kcal.round() - (usual._onFeet ? min<int>(moved, included) : included);
    // Zmeraná spotreba môže byť aj nižšia než pokojová zo vzorca. Platí zmeraná.
    final lying = min<int>(resting.round(), still);
    return DayEnergy._(lying, still - lying, moved);
  }

  /// Aj keby človek celý deň ležal.
  final int resting;

  /// Trávenie, sedenie a bežné chodenie po dome alebo v práci.
  final int everyday;
  final int movement;

  int get spent => resting + everyday + movement;
}

/// Cieľ jedného dňa: cieľ dňa posediačky a k nemu celý zaznamenaný pohyb. Nastavený deficit tak platí každý deň.
///
/// Nastavený denný cieľ počíta s bežným pohybom, ten sa z neho preto najprv odráta. V celých kcal ako [DayEnergy].
class DayGoal {
  const DayGoal._(this.base, this.added, this.covered);

  /// [usual] je `null`, kým sa bežná spotreba nedá určiť. Vtedy sa nevie, koľko pohybu v cieli je, a cieľ sa nemení.
  factory DayGoal(double goal, {required UsualDay? usual, required Sex? sex, required double movement}) {
    final whole = goal.round();
    if (usual == null) return DayGoal._(whole, 0, 0);
    final included = usual.movement.round();
    // Kto je na nohách aj bez zaznamenanej chôdze, bežný pohyb vydá tak či tak. Ostatným cieľ v tichý deň klesne,
    // ale nie pod bezpečný príjem.
    final floor = usual._onFeet ? whole : min<int>(whole, lowIntakeKcal(sex ?? Sex.female).round());
    final base = max<int>(whole - included, floor);
    final covered = base - (whole - included);
    return DayGoal._(base, max(0, movement.round() - covered), covered);
  }

  /// Cieľ dňa bez zaznamenaného pohybu.
  final int base;

  /// O koľko ho zaznamenaný pohyb zvýšil.
  final int added;

  /// Pohyb, ktorý je už v [base], a preto cieľ nezvyšuje.
  final int covered;

  int get kcal => base + added;
}

/// Pod týmto denným príjmom appka varuje a sama ho nenavrhne.
double lowIntakeKcal(Sex sex) => sex == Sex.male ? 1500 : 1200;

/// [spentKcal] je denná spotreba, z nej a z cieľa vyplýva tempo chudnutia.
Set<GoalWarning> goalWarnings(
  Sex sex, {
  required double goalKcal,
  required double spentKcal,
  required double weightKg,
}) => {
  if (goalKcal < lowIntakeKcal(sex)) GoalWarning.lowIntake,
  if ((spentKcal - goalKcal) * 7 / kcalPerKg > 0.01 * weightKg) GoalWarning.fastLoss,
};
