import 'dart:math';

/// Energia kilogramu telesnej hmotnosti, zaužívané priblíženie.
const kcalPerKg = 7700.0;

/// Pohlavie na výpočet pokojovej spotreby.
enum Sex { male, female }

enum GoalWarning { lowIntake, fastLoss }

/// Skutočná denná spotreba. Vždy sa ukazuje ako rozsah od [low] do [high].
class Expenditure {
  const Expenditure({required this.kcal, required this.errorKcal, required this.days});

  final double kcal;

  /// Jedna štandardná odchýlka, bez chýb v zápise jedla.
  final double errorKcal;
  final int days;

  double get low => kcal - errorKcal;
  double get high => kcal + errorKcal;

  /// Od 28 dní je výsledok použiteľný, dovtedy len hrubý.
  bool get usable => days >= 28;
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
  final points = [
    for (final e in weights.entries)
      if (inside(e.key)) (x: e.key.difference(start).inDays.toDouble(), y: e.value),
  ];
  if (days < 14 || eaten.length < 0.8 * days || points.length < 10) return null;

  final n = points.length;
  final mx = points.fold(0.0, (s, p) => s + p.x) / n;
  final my = points.fold(0.0, (s, p) => s + p.y) / n;
  final sxx = points.fold(0.0, (s, p) => s + pow(p.x - mx, 2));
  final slope = points.fold(0.0, (s, p) => s + (p.x - mx) * (p.y - my)) / sxx;
  final residuals = points.fold(0.0, (s, p) => s + pow(p.y - my - slope * (p.x - mx), 2));
  // Pod bežné denné kolísanie 0,7 kg neklesne: pokojná séria vážení je skôr náhoda než presnosť.
  final sigma = max(0.7, sqrt(residuals / (n - 2)));
  return Expenditure(
    kcal: eaten.reduce((a, b) => a + b) / eaten.length - kcalPerKg * slope,
    errorKcal: kcalPerKg * sigma / sqrt(sxx),
    days: days,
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

/// Odhad výdaja jedného celého dňa. Časti sú v celých kcal, aby súčet na obrazovke sedel.
class DayEnergy {
  /// [movement] je energia zaznamenaného pohybu navyše oproti pokoju.
  DayEnergy({required double resting, required double activityFactor, required double movement})
    : resting = resting.round(),
      everyday = (resting * (activityFactor - walksInFactor(activityFactor) - 1)).round(),
      movement = movement.round();

  /// Aj keby človek celý deň ležal.
  final int resting;

  /// Trávenie, sedenie a bežné chodenie po dome alebo v práci.
  final int everyday;
  final int movement;

  int get spent => resting + everyday + movement;
}

/// Koľko z koeficientu aktivity je prechádzka. „Denne sa prejdem“ ju už obsahuje, so zaznamenanou by sa
/// rátala dvakrát.
double walksInFactor(double factor) => factor == 1.375 ? 1.375 - 1.2 : 0;

/// O koľko kcal sa zvýši cieľ dňa, aby pri väčšom pohybe zostal nastavený deficit.
///
/// [included] je pohyb, ktorý je už v bežnej spotrebe, a teda aj v cieli; `null` = nevie sa. Pod cieľ sa
/// neklesá ani v deň bez pohybu.
int goalBonus({required double movement, required double? included}) =>
    included == null ? 0 : max(0, movement.round() - included.round());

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
