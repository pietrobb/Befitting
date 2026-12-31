import 'package:drift/drift.dart';

import '../day.dart';
import '../expenditure.dart';
import '../food_groups.dart';
import '../nutrition.dart';
import 'database.dart';
import 'tables.dart';

/// Potvrdené jedlá jedného dňa.
class DayIntake {
  const DayIntake({
    required this.parts,
    required this.nutrients,
    required this.closed,
    this.saltG = 0,
    this.saltedKcal = 0,
  });

  final Map<DayPart, double> parts;

  /// Súčet dňa.
  final Nutrients nutrients;

  /// Len uzavretý deň vstupuje do priemeru a spotreby. S nepotvrdeným jedlom je neúplný, a teda ešte neplatí.
  final bool closed;

  /// Soľ z položiek, pri ktorých je známa, a kalórie týchto položiek.
  final double saltG;
  final double saltedKcal;

  double get kcal => nutrients.kcal;
  double get alcoholG => nutrients.alcohol;
}

/// Poddotaz s uzavretými dňami. Skončený deň s jedlom je uzavretý sám, ak ho používateľ znova neotvoril.
String closedDays(DateTime today) =>
    '''
    SELECT day FROM days WHERE closed = 1
    UNION SELECT day FROM meals
    WHERE day < '${dayKey(today)}' AND deleted_at IS NULL
      AND day NOT IN (SELECT day FROM days WHERE closed IS NOT NULL)''';

extension StatsDb on BefittingDb {
  /// Dni s jedlom alebo uzavreté dni od [from] po [today] vrátane.
  Future<Map<DateTime, DayIntake>> intakeByDay(DateTime from, DateTime today) async {
    final rows = await customSelect(
      '''
      SELECT m.day AS day, m.part AS part, sum(i.kcal) AS kcal, sum(i.protein) AS protein, sum(i.carbs) AS carbs,
             sum(i.fat) AS fat, sum(i.fiber) AS fiber, sum(i.alcohol) AS alcohol,
             coalesce(sum(i.salt), 0.0) AS salt, sum(CASE WHEN i.salt IS NULL THEN 0.0 ELSE i.kcal END) AS salted
      FROM meals m JOIN meal_items i ON i.meal = m.id
      WHERE m.day BETWEEN ? AND ? AND m.status = 'confirmed' AND m.deleted_at IS NULL AND i.deleted_at IS NULL
      GROUP BY m.day, m.part''',
      variables: [Variable(dayKey(from)), Variable(dayKey(today))],
      readsFrom: {meals, mealItems},
    ).get();
    final closedRows = await customSelect(
      '''
      SELECT d.day AS day FROM (${closedDays(today)}) d
      WHERE d.day BETWEEN ? AND ? AND NOT EXISTS (
        SELECT 1 FROM meals m WHERE m.day = d.day AND m.status <> 'confirmed' AND m.deleted_at IS NULL)''',
      variables: [Variable(dayKey(from)), Variable(dayKey(today))],
      readsFrom: {days, meals},
    ).get();
    final closed = {for (final r in closedRows) r.read<String>('day')};
    final parts = <String, Map<DayPart, double>>{for (final d in closed) d: {}};
    final sums = <String, Nutrients>{};
    final salt = <String, ({double grams, double kcal})>{};
    for (final r in rows) {
      final day = r.read<String>('day');
      final n = Nutrients(
        kcal: r.read<double>('kcal'),
        protein: r.read<double>('protein'),
        carbs: r.read<double>('carbs'),
        fat: r.read<double>('fat'),
        fiber: r.read<double>('fiber'),
        alcohol: r.read<double>('alcohol'),
      );
      (parts[day] ??= {})[DayPart.values.byName(r.read<String>('part'))] = n.kcal;
      sums[day] = (sums[day] ?? const Nutrients()) + n;
      final s = salt[day] ?? (grams: 0, kcal: 0);
      salt[day] = (grams: s.grams + r.read<double>('salt'), kcal: s.kcal + r.read<double>('salted'));
    }
    return {
      for (final MapEntry(:key, :value) in parts.entries)
        dayFromKey(key): DayIntake(
          parts: value,
          nutrients: sums[key] ?? const Nutrients(),
          closed: closed.contains(key),
          saltG: salt[key]?.grams ?? 0,
          saltedKcal: salt[key]?.kcal ?? 0,
        ),
    };
  }

  /// Priemerná hodnota miery za deň.
  Future<Map<DateTime, double>> measuresByDay(MeasureKind kind, DateTime from, DateTime to) async {
    final mean = bodyMeasures.value.avg();
    final q = selectOnly(bodyMeasures)
      ..addColumns([bodyMeasures.day, mean])
      ..where(
        bodyMeasures.kind.equalsValue(kind) &
            const CustomExpression(validMeasure) &
            bodyMeasures.day.isBetweenValues(dayKey(from), dayKey(to)),
      )
      ..groupBy([bodyMeasures.day])
      ..orderBy([OrderingTerm.asc(bodyMeasures.day)]);
    return {for (final r in await q.get()) dayFromKey(r.read(bodyMeasures.day)!): r.read(mean)!};
  }

  /// Skupiny potravín od najväčšieho zdroja kalórií.
  Future<List<({String name, double kcal})>> sources(DateTime from, DateTime to) async {
    final rows = await customSelect(
      '''
      SELECT i.name AS name, i.food_group AS food_group, sum(i.kcal) AS kcal, sum(i.alcohol) AS alcohol
      FROM meals m JOIN meal_items i ON i.meal = m.id
      WHERE m.day BETWEEN ? AND ? AND m.status = 'confirmed' AND m.deleted_at IS NULL AND i.deleted_at IS NULL
      GROUP BY i.name, i.food_group''',
      variables: [Variable(dayKey(from)), Variable(dayKey(to))],
      readsFrom: {meals, mealItems},
    ).get();
    final sums = <String, double>{};
    for (final r in rows) {
      final group = foodGroup(
        r.read<String>('name'),
        group: FoodGroup.values.asNameMap()[r.read<String?>('food_group')],
        alcohol: r.read<double>('alcohol') > 1,
      );
      sums[group] = (sums[group] ?? 0) + r.read<double>('kcal');
    }
    return [for (final MapEntry(:key, :value) in sums.entries) (name: key, kcal: value)]
      ..sort((a, b) => b.kcal.compareTo(a.kcal));
  }

  /// Skutočná spotreba z posledných týždňov, `null` kým nie je dosť údajov.
  ///
  /// Dnešok sa ráta, až keď je uzavretý.
  Future<Expenditure?> expenditureOn(DateTime today) async {
    final from = today.subtract(const Duration(days: 45));
    final eaten = {
      for (final MapEntry(:key, :value) in (await intakeByDay(from, today)).entries)
        if (value.closed) key: value.kcal,
    };
    return recentExpenditure(
      to: eaten.containsKey(today) ? today : today.subtract(const Duration(days: 1)),
      intake: eaten,
      weights: await measuresByDay(MeasureKind.weight, from, today),
    );
  }

  /// Pokojová spotreba za deň podľa výšky, veku a váhy platnej vo chvíli [at], `null` pri neúplných údajoch.
  ///
  /// Vek je podľa dňa [day], lebo ten sa končí až po polnoci a na Silvestra by [at] bolo už v ďalšom roku.
  Future<double?> restingAt(DateTime at, {DateTime? day}) async {
    final p = await profile();
    final weight = await weightAt(at.millisecondsSinceEpoch);
    if (p.sex == null || p.birthYear == null || p.heightCm == null || weight == null) return null;
    return restingKcal(p.sex!, weightKg: weight, heightCm: p.heightCm!, age: (day ?? at).year - p.birthYear!);
  }

  /// Bežná denná spotreba platná v dni [day]: zmeraná z denníka, a kým na to nie je dosť údajov, odhadnutá.
  ///
  /// Deň mimo dnešného merania má vlastné z obdobia, do ktorého patrí. Vtedy bola iná váha aj pohyb a zmeraný deň
  /// má zostať zmeraný, aj keď sa potom prestalo zapisovať.
  Future<UsualDay?> usualOn(DateTime day, {required DateTime today}) async {
    final resting = await restingAt(DateTime(day.year, day.month, day.day + 1, 4), day: day);
    var measured = await expenditureOn(today);
    if (!_measures(measured, day)) measured = await _expenditureAround(day, today);
    if (measured != null) {
      final from = measured.to.subtract(Duration(days: measured.days - 1));
      return UsualDay.measured(
        measured,
        resting: resting,
        movement: await walkedKcal(from, measured.to) / measured.days,
      );
    }
    if (resting == null) return null;
    return UsualDay.estimated(resting: resting, activityFactor: (await profile()).activityFactor);
  }

  static bool _measures(Expenditure? e, DateTime day) =>
      e != null && e.usable && !day.isBefore(e.to.subtract(Duration(days: e.days - 1)));

  /// Použiteľné meranie z obdobia, do ktorého patrí skončený deň [day] a ktoré sa končí čo najskôr po ňom.
  Future<Expenditure?> _expenditureAround(DateTime day, DateTime today) async {
    if (!day.isBefore(today)) return null;
    final from = day.subtract(const Duration(days: 45));
    final last = day.add(const Duration(days: 42));
    final until = last.isBefore(today) ? last : today;
    final eaten = {
      for (final MapEntry(:key, :value) in (await intakeByDay(from, until)).entries)
        if (value.closed) key: value.kcal,
    };
    final weights = await measuresByDay(MeasureKind.weight, from, until);
    for (var to = day; to.isBefore(until); to = to.add(const Duration(days: 1))) {
      final e = recentExpenditure(to: to, intake: eaten, weights: weights);
      if (_measures(e, day)) return e;
    }
    return null;
  }

  /// Energia uložených prechádzok po dňoch od [from] po [to] vrátane, deň bez prechádzky chýba.
  Future<Map<DateTime, double>> walkedByDay(DateTime from, DateTime to) async {
    final sum = activities.energyKcal.sum();
    final q = selectOnly(activities)
      ..addColumns([activities.day, sum])
      ..where(activities.deletedAt.isNull() & activities.day.isBetweenValues(dayKey(from), dayKey(to)))
      ..groupBy([activities.day]);
    return {for (final r in await q.get()) dayFromKey(r.read(activities.day)!): r.read(sum) ?? 0};
  }

  /// Energia uložených prechádzok od [from] po [to] vrátane.
  Future<double> walkedKcal(DateTime from, DateTime to) async {
    final sum = activities.energyKcal.sum();
    final q = selectOnly(activities)
      ..addColumns([sum])
      ..where(activities.deletedAt.isNull() & activities.day.isBetweenValues(dayKey(from), dayKey(to)));
    return (await q.getSingle()).read(sum) ?? 0;
  }
}
