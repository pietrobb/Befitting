import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart';

import '../i18n.dart';
import 'database.dart';
import 'stats.dart';
import 'tables.dart';

/// Verzia tvaru zálohy. Zvýši sa, keď ju staršia appka už neprečíta. Od verzie 2 je databáza rozdelená na časti.
const backupFormat = 2;

/// Koľko riadkov tabuľky je najviac v jednej časti. Naraz sa v pamäti drží len jedna.
const backupRows = 5000;

/// Časť zálohy: názov tabuľky, stĺpce raz a potom riadky.
typedef BackupPart = Map<String, Object?>;

/// Časti databázy zo zálohy verzie 1, ktorá mala všetky tabuľky v jednom súbore.
Iterable<BackupPart> partsOf(Map<String, Object?> dump) sync* {
  for (final MapEntry(:key, :value) in (dump['tables'] as Map).entries) {
    final {'columns': columns, 'rows': List rows} = value as Map;
    for (var i = 0; i < rows.length; i += backupRows) {
      yield {'table': key, 'columns': columns, 'rows': rows.sublist(i, min(i + backupRows, rows.length))};
    }
  }
}

extension BackupDb on BefittingDb {
  /// Všetky tabuľky tak, ako sú v databáze v jednom okamihu, po častiach do [write].
  Future<void> dumpParts(FutureOr<void> Function(BackupPart part) write) => transaction(() async {
    for (final t in allTables) {
      final columns = [for (final c in t.$columns) c.name];
      for (var from = 0; ; from += backupRows) {
        final rows = await customSelect('SELECT * FROM ${t.actualTableName} LIMIT $backupRows OFFSET $from').get();
        if (rows.isEmpty) break;
        await write({
          'table': t.actualTableName,
          'columns': columns,
          'rows': [
            for (final r in rows) [for (final c in columns) r.data[c]],
          ],
        });
        if (rows.length < backupRows) break;
      }
    }
  });

  /// Nahradí celý obsah databázy časťami zálohy s verziou schémy [schema]. Pri chybe zostane pôvodný obsah.
  Future<void> loadParts(Iterable<BackupPart> parts, {required int format, required int schema}) async {
    if (format > backupFormat || schema > schemaVersion) {
      throw FormatException(tr('Záloha je z novšej verzie appky.'));
    }
    final tables = {for (final t in allTables) t.actualTableName: t};
    try {
      await transaction(() async {
        await customStatement('PRAGMA defer_foreign_keys = ON');
        await clear();
        for (final part in parts) {
          final t = tables[part['table'] as String];
          if (t == null) continue;
          // Tabuľka, ktorú staršia verzia nemala, zostane prázdna, chýbajúci stĺpec dostane predvolenú hodnotu.
          // Čo migrácia dopĺňa z ostatných údajov, treba doplniť aj na konci obnovy.
          final columns = part['columns'] as List;
          if (!columns.every(t.columnsByName.containsKey)) throw FormatException(tr('Neznámy údaj v zálohe.'));
          final sql =
              'INSERT INTO ${t.actualTableName} (${columns.join(', ')}) VALUES (${columns.map((_) => '?').join(', ')})';
          final rows = [for (final r in part['rows'] as List) List<Object?>.from(r as List)];
          await batch((b) {
            for (final r in rows) {
              b.customStatement(sql, r);
            }
          });
        }
        if (schema < 6) {
          final last = (await customSelect('SELECT max(id) AS id FROM change_logs').getSingle()).read<int?>('id') ?? 0;
          await protectOldItems();
          // Doplnenie nie je úprava používateľa, do histórie nepatrí.
          await customStatement('DELETE FROM change_logs WHERE id > ?', [last]);
        }
      });
    } on TypeError {
      throw FormatException(tr('Toto nie je záloha appky Befitting.'));
    }
  }

  /// Zmaže všetko, aj kôš a históriu zmien.
  Future<void> clear() => transaction(() async {
    await customStatement('PRAGMA defer_foreign_keys = ON');
    for (final t in allTables) {
      await customStatement('DELETE FROM ${t.actualTableName}');
    }
  });

  /// [clear] a prepísanie súboru, aby v ňom zmazané údaje nezostali čitateľné.
  Future<void> wipe() async {
    await clear();
    await customStatement('VACUUM');
  }

  /// Koľko záznamov používateľ má, bez koša.
  Future<({int meals, int tracks, int measures, int photos})> counts() async {
    final r = await customSelect('''
      SELECT (SELECT count(*) FROM meals WHERE deleted_at IS NULL) AS meals,
             (SELECT count(*) FROM activities WHERE deleted_at IS NULL) AS tracks,
             (SELECT count(*) FROM body_measures WHERE $validMeasure) AS measures,
             (SELECT count(*) FROM photos p JOIN meals m ON m.id = p.meal
              WHERE p.deleted_at IS NULL AND m.deleted_at IS NULL) AS photos''').getSingle();
    return (
      meals: r.read<int>('meals'),
      tracks: r.read<int>('tracks'),
      measures: r.read<int>('measures'),
      photos: r.read<int>('photos'),
    );
  }

  /// Tabuľky pre Excel, kľúč je názov súboru. Rátajú sa potvrdené jedlá, kôš v nich nie je.
  Future<Map<String, String>> csvFiles(DateTime today) async => {
    for (final MapEntry(:key, :value) in _csv(today).entries) key: await _table(value),
  };

  Future<String> _table(String sql) async {
    final rows = await customSelect(sql).get();
    final names = rows.isEmpty ? await _columnsOf(sql) : [...rows.first.data.keys];
    // Značka na začiatku povie Excelu, že diakritika je v UTF-8.
    return '\uFEFF${[
      names.map(tr).join(_separator),
      for (final r in rows) [for (final n in names) csvCell(_fixed.contains(n) && r.data[n] is String ? tr(r.data[n] as String) : r.data[n])].join(_separator),
    ].join('\r\n')}\r\n';
  }

  /// Prázdna tabuľka má tiež hlavičku.
  Future<List<String>> _columnsOf(String sql) async {
    final r = await customSelect('SELECT * FROM (SELECT 1) LEFT JOIN ($sql) ON 1').getSingle();
    return [...r.data.keys.skip(1)];
  }

  /// Oprava starého merania. Opravené prevzaté je už vlastné, ďalšie načítanie ho neprepíše.
  Future<void> fixMeasure(String id, double value) => (update(bodyMeasures)..where((m) => m.id.equals(id))).write(
    BodyMeasuresCompanion(value: Value(value), source: const Value(RecordSource.manual)),
  );
}

/// Stĺpce, v ktorých sú len slová appky. Názvy jedál sa neprekladajú.
const _fixed = {'časť dňa', 'uzavretý', 'ako sa spalo', 'nálada', 'zdroj', 'miera', 'druh'};

/// Kde je v číslach čiarka, čaká Excel medzi stĺpcami bodkočiarku.
String get _separator => I18n.decimal == ',' ? ';' : ',';

/// Bunka pre Excel v jazyku appky.
String csvCell(Object? v) {
  if (v == null) return '';
  if (v is double) return '${(v * 100).round() / 100}'.replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', I18n.decimal);
  if (v is! String) return '$v';
  // Text z obalu alebo od AI sa v Exceli nesmie spustiť ako vzorec.
  final safe = v.startsWith(RegExp(r'[=+\-@\t\r]')) ? "'$v" : v;
  return safe.contains(RegExp('[$_separator"\r\n]')) ? '"${safe.replaceAll('"', '""')}"' : safe;
}

String _time(String at) => "strftime('%Y-%m-%d %H:%M', $at / 1000 + utc_offset_min * 60, 'unixepoch')";

String _feeling(String column) =>
    "CASE $column WHEN 'good' THEN 'dobre' WHEN 'fair' THEN 'tak-tak' WHEN 'bad' THEN 'zle' END";

const _parts =
    "CASE m.part WHEN 'breakfast' THEN 'raňajky' WHEN 'lunch' THEN 'obed' WHEN 'dinner' THEN 'večera' "
    "ELSE 'desiata alebo olovrant' END";

Map<String, String> _csv(DateTime today) => {
  'dni.csv':
      '''
    WITH eaten AS (
      SELECT m.day, sum(i.kcal) kcal, sum(i.protein) protein, sum(i.carbs) carbs, sum(i.fat) fat,
             sum(i.fiber) fiber, sum(i.alcohol) alcohol, sum(i.salt) salt
      FROM meals m JOIN meal_items i ON i.meal = m.id
      WHERE m.status = 'confirmed' AND m.deleted_at IS NULL AND i.deleted_at IS NULL GROUP BY m.day),
    moved AS (
      SELECT day, sum(distance_m) m, sum(ascent_m) up, sum(energy_kcal) kcal
      FROM activities WHERE deleted_at IS NULL GROUP BY day),
    body AS (
      SELECT day, avg(CASE kind WHEN 'weight' THEN value END) kg, avg(CASE kind WHEN 'waist' THEN value END) cm
      FROM body_measures WHERE $validMeasure GROUP BY day),
    every AS (
      SELECT day FROM eaten UNION SELECT day FROM moved UNION SELECT day FROM body
      UNION SELECT day FROM step_days UNION SELECT day FROM health_days UNION SELECT day FROM days)
    SELECT e.day AS "deň", CASE WHEN e.day IN (${closedDays(today)}) THEN 'áno' ELSE 'nie' END AS "uzavretý",
           t.kcal AS "príjem kcal", t.protein AS "bielkoviny g", t.carbs AS "sacharidy g", t.fat AS "tuky g",
           t.fiber AS "vláknina g", t.alcohol AS "alkohol g", t.salt AS "soľ g", b.kg AS "váha kg", b.cm AS "pás cm",
           nullif(max(coalesce(s.steps, -1), coalesce(h.steps, -1)), -1) AS "kroky",
           v.m / 1000 AS "trasy km", v.up AS "stúpanie m", v.kcal AS "energia trás kcal",
           h.sleep_min / 60.0 AS "spánok h", h.resting_bpm AS "pokojový tep",
           ${_feeling('d.sleep')} AS "ako sa spalo", ${_feeling('d.mood')} AS "nálada", d.note AS "poznámka"
    FROM every e LEFT JOIN eaten t ON t.day = e.day LEFT JOIN moved v ON v.day = e.day
         LEFT JOIN body b ON b.day = e.day LEFT JOIN step_days s ON s.day = e.day
         LEFT JOIN health_days h ON h.day = e.day LEFT JOIN days d ON d.day = e.day
    ORDER BY e.day''',
  'jedla.csv':
      '''
    SELECT m.day AS "deň", ${_time('m.at')} AS "čas", $_parts AS "časť dňa", m.original_text AS "zápis",
           sum(i.kcal) AS "kcal", sum(i.protein) AS "bielkoviny g", sum(i.carbs) AS "sacharidy g",
           sum(i.fat) AS "tuky g", sum(i.fiber) AS "vláknina g", sum(i.alcohol) AS "alkohol g", sum(i.salt) AS "soľ g"
    FROM meals m LEFT JOIN meal_items i ON i.meal = m.id AND i.deleted_at IS NULL
    WHERE m.status = 'confirmed' AND m.deleted_at IS NULL GROUP BY m.id ORDER BY m.at''',
  'polozky.csv':
      '''
    SELECT m.day AS "deň", ${_time('m.at')} AS "čas", i.name AS "názov", i.grams AS "množstvo", i.unit AS "jednotka",
           i.kcal AS "kcal", i.protein AS "bielkoviny g", i.carbs AS "sacharidy g", i.fat AS "tuky g",
           i.fiber AS "vláknina g", i.alcohol AS "alkohol g", i.salt AS "soľ g",
           CASE i.source WHEN 'packaging' THEN 'obal' WHEN 'own' THEN 'vlastné' WHEN 'database' THEN 'databáza'
                WHEN 'table' THEN 'tabuľka' WHEN 'aiEstimate' THEN 'odhad AI' ELSE 'ručne' END AS "zdroj"
    FROM meal_items i JOIN meals m ON m.id = i.meal
    WHERE m.status = 'confirmed' AND m.deleted_at IS NULL AND i.deleted_at IS NULL ORDER BY m.at, i.rowid''',
  'miery.csv':
      '''
    SELECT day AS "deň", ${_time('at')} AS "čas", CASE kind WHEN 'weight' THEN 'váha' ELSE 'pás' END AS "miera",
           value AS "hodnota", CASE kind WHEN 'weight' THEN 'kg' ELSE 'cm' END AS "jednotka"
    FROM body_measures WHERE $validMeasure ORDER BY at''',
  'aktivity.csv':
      '''
    SELECT day AS "deň", ${_time('at')} AS "začiatok", (end_at - at) / 60000 AS "trvanie min",
           CASE kind WHEN 'walk' THEN 'chôdza' WHEN 'run' THEN 'beh' WHEN 'indoor' THEN 'pohyb doma'
                WHEN 'bike' THEN 'bicykel' WHEN 'scooter' THEN 'kolobežka' WHEN 'skates' THEN 'korčule'
                WHEN 'unplaced' THEN 'bez GPS' ELSE 'iné' END AS "druh",
           distance_m / 1000 AS "km", ascent_m AS "stúpanie m", descent_m AS "klesanie m", steps AS "kroky",
           energy_kcal AS "energia kcal"
    FROM activities WHERE deleted_at IS NULL ORDER BY at''',
};
