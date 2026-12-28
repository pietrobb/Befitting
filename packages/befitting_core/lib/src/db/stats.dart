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

extension StatsDb on BefittingDb {
  /// Dni s jedlom alebo uzavreté dni od [from] po [to] vrátane.
  Future<Map<DateTime, DayIntake>> intakeByDay(DateTime from, DateTime to) async {
    final rows = await customSelect(
      '''
      SELECT m.day AS day, m.part AS part, sum(i.kcal) AS kcal, sum(i.alcohol) AS alcohol
      FROM meals m JOIN meal_items i ON i.meal = m.id
      WHERE m.day BETWEEN ? AND ? AND m.status = 'confirmed' AND m.deleted_at IS NULL AND i.deleted_at IS NULL
      GROUP BY m.day, m.part''',
      variables: [Variable(dayKey(from)), Variable(dayKey(to))],
      readsFrom: {meals, mealItems},
    ).get();
    final closedRows = await customSelect(
      '''
      SELECT d.day AS day FROM days d
      WHERE d.closed = 1 AND d.day BETWEEN ? AND ? AND NOT EXISTS (
        SELECT 1 FROM meals m WHERE m.day = d.day AND m.status <> 'confirmed' AND m.deleted_at IS NULL)''',
      variables: [Variable(dayKey(from)), Variable(dayKey(to))],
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
      SELECT i.name AS name, sum(i.kcal) AS kcal, sum(i.alcohol) AS alcohol
      FROM meals m JOIN meal_items i ON i.meal = m.id
      WHERE m.day BETWEEN ? AND ? AND m.status = 'confirmed' AND m.deleted_at IS NULL AND i.deleted_at IS NULL
      GROUP BY i.name''',
      variables: [Variable(dayKey(from)), Variable(dayKey(to))],
      readsFrom: {meals, mealItems},
    ).get();
    final sums = <String, double>{};
    for (final r in rows) {
      final group = foodGroup(r.read<String>('name'), alcohol: r.read<double>('alcohol') > 1);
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

  /// Dočasný odhad podľa výšky, veku a poslednej váhy, `null` pri neúplných údajoch.
  Future<double?> estimatedKcal(DateTime now) async {
    final p = await profile();
    final weight = await weightAt(now.millisecondsSinceEpoch);
    if (p.sex == null || p.birthYear == null || p.heightCm == null || weight == null) return null;
    final age = now.year - p.birthYear!;
    return restingKcal(p.sex!, weightKg: weight, heightCm: p.heightCm!, age: age) * p.activityFactor;
  }
}
