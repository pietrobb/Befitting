import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';

const _channel = MethodChannel('befitting/tracking');

enum HealthType { steps, weight, heart, sleep }

/// `missing` = telefón ho nemá, `update` = treba ho nainštalovať alebo aktualizovať.
enum HealthState { ready, update, missing }

typedef HealthStatus = ({HealthState state, Set<HealthType> granted});
typedef HealthRead = ({List<HealthWeight> weights, List<HealthDay> days});

/// Health Connect v telefóne, na iPhone appka Zdravie. Len sa z nich číta.
abstract final class Health {
  /// iPhone neprezradí, čo používateľ povolil. [HealthStatus.granted] je preto po otázke všetko, pred ňou nič.
  static bool apple = Platform.isIOS;

  static String get name => apple ? tr('Zdravie') : 'Health Connect';

  static HealthStatus _status(Map<String, Object?>? r) => (
    state: HealthState.values.asNameMap()[r?['state']] ?? HealthState.missing,
    granted: {for (final t in (r?['granted'] as List?) ?? const []) ?HealthType.values.asNameMap()[t]},
  );

  static Future<HealthStatus> status() async => _status(await _channel.invokeMapMethod<String, Object?>('healthState'));

  /// Otázka systému, čo smie appka čítať. Odpovie po jej zavretí.
  static Future<HealthStatus> ask() async => _status(await _channel.invokeMapMethod<String, Object?>('healthAsk'));

  /// Povolenia appky v Health Connect, alebo obchod, keď treba Health Connect nainštalovať. Na iPhone appka Zdravie.
  static Future<void> openSettings() => _channel.invokeMethod('healthSettings');

  /// Povolené údaje dní od [from] po [to] vrátane.
  static Future<HealthRead> read(DateTime from, DateTime to) async {
    final r = await _channel.invokeMapMethod<String, Object?>('healthRead', {'from': dayKey(from), 'to': dayKey(to)});
    return (
      weights: [
        for (final w in (r?['weights'] as List? ?? const []).cast<Map<Object?, Object?>>())
          (
            at: DateTime.fromMillisecondsSinceEpoch(w['at']! as int),
            offset: Duration(minutes: w['offsetMin']! as int),
            kg: (w['kg']! as num).toDouble(),
          ),
      ],
      days: [
        for (final d in (r?['days'] as List? ?? const []).cast<Map<Object?, Object?>>())
          HealthDay(
            day: d['day']! as String,
            steps: d['steps'] as int?,
            sleepMin: d['sleepMin'] as int?,
            restingBpm: d['restingBpm'] as int?,
            meanBpm: d['meanBpm'] as int?,
            minBpm: d['minBpm'] as int?,
            maxBpm: d['maxBpm'] as int?,
          ),
      ],
    );
  }
}

extension AppHealth on AppData {
  /// Staršie údaje než 30 dní pred povolením Health Connect nevydá.
  static const days = 29;

  /// Doplní, čo v Health Connect od posledného otvorenia pribudlo. `false` = nepodarilo sa, skúsi sa pri ďalšom otvorení.
  Future<bool> syncHealth() async {
    if (!healthOn) return true;
    try {
      final r = await Health.read(today.subtract(const Duration(days: days - 1)), today);
      if (!healthOn) return true; // Medzitým ho používateľ vypol.
      await db.saveHealthWeights(r.weights);
      await db.saveHealthDays(r.days);
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
    await movement.refresh();
    changed();
    return true;
  }

  /// Vypne čítanie. S [forget] zmaže aj všetko, čo sa už prevzalo.
  Future<void> stopHealth({required bool forget}) async {
    healthOn = false;
    if (forget) await db.forgetHealth();
    await movement.refresh();
    changed();
  }
}
