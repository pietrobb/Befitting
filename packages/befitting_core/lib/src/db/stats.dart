import 'package:drift/drift.dart';

import '../day.dart';
import '../expenditure.dart';
import '../food_groups.dart';
import 'database.dart';
import 'tables.dart';

/// Potvrdené jedlá jedného dňa.
class DayIntake {
  const DayIntake({required this.parts, required this.alcoholG, required this.closed});

  final Map<DayPart, double> parts;
  final double alcoholG;

  /// Len uzavretý deň vstupuje do priemeru a spotreby. S nepotvrdeným jedlom je neúplný, a teda ešte neplatí.
  final bool closed;

  double get kcal => parts.values.fold(0, (s, v) => s + v);
}

/// Poddotaz s uzavretými dňami. Skončený deň s jedlom je uzavretý sám, ak ho používateľ znova neotvoril.
String closedDays(DateTime today) => '''
    SELECT day FROM days WHERE closed = 1
    UNION SELECT day FROM meals
    WHERE day < '${dayKey(today)}' AND deleted_at IS NULL AND day NOT IN (SELECT day FROM days)''';

extension StatsDb on BefittingDb {
  /// Dni s jedlom alebo uzavreté dni od [from] po [today] vrátane.
  Future<Map<DateTime, DayIntake>> intakeByDay(DateTime from, DateTime today) async {
    final rows = await customSelect(
      '''
      SELECT m.day AS day, m.part AS part, sum(i.kcal) AS kcal, sum(i.alcohol) AS alcohol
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
    final alcohol = <String, double>{};
    for (final r in rows) {
      final day = r.read<String>('day');
      (parts[day] ??= {})[DayPart.values.byName(r.read<String>('part'))] = r.read<double>('kcal');
      alcohol[day] = (alcohol[day] ?? 0) + r.read<double>('alcohol');
    }
    return {
      for (final MapEntry(:key, :value) in parts.entries)
        dayFromKey(key): DayIntake(parts: value, alcoholG: alcohol[key] ?? 0, closed: closed.contains(key)),
    };
  }

  /// Priemerná hodnota miery za deň.
  Future<Map<DateTime, double>> measuresByDay(MeasureKind kind, DateTime from, DateTime to) async {
    final mean = bodyMeasures.value.avg();
    final q = selectOnly(bodyMeasures)
      ..addColumns([bodyMeasures.day, mean])
      ..where(
        bodyMeasures.kind.equalsValue(kind) &
            bodyMeasures.deletedAt.isNull() &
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
  Future<double?> restingAt(DateTime at) async {
    final p = await profile();
    final weight = await weightAt(at.millisecondsSinceEpoch);
    if (p.sex == null || p.birthYear == null || p.heightCm == null || weight == null) return null;
    return restingKcal(p.sex!, weightKg: weight, heightCm: p.heightCm!, age: at.year - p.birthYear!);
  }

  /// Dočasný odhad bežnej dennej spotreby, `null` pri neúplných údajoch.
  Future<double?> estimatedKcal(DateTime now) async {
    final resting = await restingAt(now);
    return resting == null ? null : resting * (await profile()).activityFactor;
  }

  /// Bežná denná spotreba: zmeraná z denníka, a kým na to nie je dosť údajov, odhadnutá.
  Future<double?> usualKcal(DateTime today, DateTime now) async {
    final measured = await expenditureOn(today);
    return measured != null && measured.usable ? measured.kcal : await estimatedKcal(now);
  }

  /// Energia uložených prechádzok od [from] po [to] vrátane.
  Future<double> walkedKcal(DateTime from, DateTime to) async {
    final sum = activities.energyKcal.sum();
    final q = selectOnly(activities)
      ..addColumns([sum])
      ..where(activities.deletedAt.isNull() & activities.day.isBetweenValues(dayKey(from), dayKey(to)));
    return (await q.getSingle()).read(sum) ?? 0;
  }

  /// Koľko pohybu denne je už v [usualKcal]: v zmeranej jeho priemer, v odhadnutej prechádzka z koeficientu.
  Future<double?> walksInUsual(DateTime today, DateTime now) async {
    final measured = await expenditureOn(today);
    if (measured != null && measured.usable) {
      final days = measured.days;
      return await walkedKcal(today.subtract(Duration(days: days)), today.subtract(const Duration(days: 1))) / days;
    }
    final resting = await restingAt(now);
    return resting == null ? null : resting * walksInFactor((await profile()).activityFactor);
  }
}
