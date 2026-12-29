import 'dart:math';

import 'package:drift/drift.dart';

import '../day.dart';
import 'database.dart';
import 'tables.dart';

typedef HealthWeight = ({DateTime at, Duration offset, double kg});

/// Kroky dňa z telefónu a z Health Connect. Oba zdroje rátajú tie isté kroky, preto sa nesčítajú (P10): vyššie číslo
/// má ten, kto bol pri tele dlhšie.
int? moreSteps(int? phone, int? health) => phone == null || health == null ? phone ?? health : max(phone, health);

/// Údaje, ktoré si appka so súhlasom používateľa prečítala z Health Connect.
extension HealthDb on BefittingDb {
  /// Z každého dňa si nechá prvé váženie. To isté váženie zapisuje často váha aj ďalšia appka a večerná váha sa s rannou
  /// porovnať nedá. Meranie, ktoré používateľ v appke zmazal, sa nevráti, ani keď ho predtým opravil: oprava z neho
  /// spraví vlastné, ale čas váženia mu nechá.
  Future<void> saveHealthWeights(List<HealthWeight> read) => transaction(() async {
    final first = <String, HealthWeight>{};
    for (final w in [...read]..sort((a, b) => a.at.compareTo(b.at))) {
      if (w.kg >= 20 && w.kg <= 400) first.putIfAbsent(dayKey(dayOf(w.at.toUtc(), w.offset)), () => w);
    }
    final times = {for (final w in read) w.at.millisecondsSinceEpoch};
    final known = {
      for (final m in await (select(
        bodyMeasures,
      )..where((m) => m.kind.equalsValue(MeasureKind.weight) & m.day.isIn(first.keys))).get())
        if (m.source == RecordSource.health || times.contains(m.at)) m.day: m,
    };
    for (final MapEntry(key: day, value: w) in first.entries) {
      final at = w.at.millisecondsSinceEpoch;
      final old = known[day];
      if (old == null) {
        await into(bodyMeasures).insert(
          BodyMeasuresCompanion.insert(
            at: at,
            utcOffsetMin: w.offset.inMinutes,
            day: day,
            kind: MeasureKind.weight,
            value: w.kg,
            source: RecordSource.health,
          ),
        );
      } else if (old.source == RecordSource.health && old.deletedAt == null && (old.at != at || old.value != w.kg)) {
        await (update(
          bodyMeasures,
        )..where((m) => m.id.equals(old.id))).write(BodyMeasuresCompanion(at: Value(at), value: Value(w.kg)));
      }
    }
  });

  /// Doplní dni. Údaj, ktorý sa tentoraz nenačítal, zostane.
  Future<void> saveHealthDays(List<HealthDay> read) => batch((b) {
    for (final h in read) {
      final known = h.toCompanion(true);
      b.insert(healthDays, known, onConflict: DoUpdate((_) => known));
    }
  });

  Future<Map<DateTime, HealthDay>> healthByDay() async => {
    for (final h in await select(healthDays).get()) dayFromKey(h.day): h,
  };

  Future<bool> hasHealth() async {
    final r = await customSelect('''
      SELECT EXISTS (SELECT 1 FROM health_days)
          OR EXISTS (SELECT 1 FROM body_measures WHERE source = 'health') AS found''').getSingle();
    return r.read<bool>('found');
  }

  /// Zmaže všetko prevzaté, aj z koša a z histórie zmien.
  Future<void> forgetHealth() => transaction(() async {
    await customStatement('''
      DELETE FROM change_logs WHERE changed_table = 'body_measures'
        AND record IN (SELECT id FROM body_measures WHERE source = 'health')''');
    await (delete(bodyMeasures)..where((m) => m.source.equalsValue(RecordSource.health))).go();
    await delete(healthDays).go();
  });
}
