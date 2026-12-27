import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/foundation.dart';

import 'tracking.dart';

/// Trasy, kroky a stav sledovania, spoločné pre všetky obrazovky.
class Movement extends ChangeNotifier {
  Movement(this._db);

  final BefittingDb _db;

  /// `null`, kým sa nič nenačítalo.
  TrackingStatus? status;

  /// Od najnovšej.
  List<Track> tracks = const [];
  BatteryReport battery = const BatteryReport();
  double? weight;

  /// Energia trás, `null` bez váhy alebo pri inom pohybe než chôdza.
  Map<Track, double?> energy = const {};
  Map<String, int> _steps = const {};

  Future<void> _last = Future.value();
  bool _busy = false;

  /// Načíta všetko znova. Po zmene ju treba počkať, preto sa nepripojí k načítaniu spred zmeny.
  Future<void> refresh() => _last = _last.then((_) => _load(), onError: (_) => _load());

  /// Pravidelné obnovenie, pomalé načítanie sa nehromadí.
  void poll() {
    if (!_busy) refresh();
  }

  Future<void> _load() async {
    _busy = true;
    try {
      final s = await Tracking.status();
      final found = await Tracking.tracks(s.tracksDir);
      final b = await Tracking.battery(s.tracksDir);
      final w = await _db.weightAt(DateTime.now().millisecondsSinceEpoch);
      final known = w == weight ? energy : const <Track, double?>{};
      final e = {for (final t in found) t: known.containsKey(t) && t.kind != null ? known[t] : await _db.saveTrack(t)};
      _steps = {...await _db.steps(), ...s.stepDays};
      status = s;
      tracks = found;
      battery = b;
      weight = w;
      energy = e;
      notifyListeners();
    } finally {
      _busy = false;
    }
  }

  /// Kroky sa menia každú sekundu, súbory trás stačí čítať redšie.
  Future<void> refreshSteps() async {
    if (status == null) return;
    status = await Tracking.status();
    notifyListeners();
  }

  /// Trasy dňa od rána.
  List<Track> tracksOn(DateTime day) => [
    for (final t in tracks.reversed)
      if (t.day == day) t,
  ];

  /// Všetky kroky dňa, aj mimo trás. `null`, keď ich nemal kto rátať.
  int? stepsOn(DateTime day) => dayKey(day) == status?.today ? status!.stepsToday : _steps[dayKey(day)];

  Future<void> delete(Track t) async {
    await _db.trashTrack(t.id, DateTime.now());
    await Tracking.delete(t.id);
    await refresh();
  }

  Future<void> decide(Track t, {required bool keep}) async {
    await Tracking.decide(t.id, keep: keep);
    await refresh();
  }

  Future<void> setWeight(double kg) async {
    await _db.setWeight(kg, DateTime.now());
    await refresh();
  }
}
