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

  List<KnownRoute> _named = const [];

  /// Tvary na porovnanie trás, počítajú sa až pri prvom pohľade na trasu.
  final _shapes = <Track, RouteShape?>{};
  RouteShape? _shape(Track t) => _shapes.putIfAbsent(t, () => RouteShape.of(t));
  final _names = <Track, KnownRoute?>{};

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
      final named = await _db.namedRoutes();
      if (!listEquals(named, _named)) _names.clear();
      _named = named;
      _shapes.removeWhere((t, _) => !found.contains(t));
      _names.removeWhere((t, _) => !found.contains(t));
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

  /// Pomenovaná trasa, po ktorej sa išlo, `null` = žiadna známa.
  KnownRoute? nameOf(Track t) => _names.putIfAbsent(t, () {
    if (_named.isEmpty) return null;
    final shape = _shape(t);
    if (shape == null) return null;
    return _named.where((r) => RouteShape.decode(r.shape)?.sameAs(shape) ?? false).firstOrNull;
  });

  /// Všetky prechody tej istej cesty rovnakým spôsobom od najnovšieho, aj s [t].
  List<Track> passesOf(Track t) {
    final shape = _shape(t);
    if (shape == null) return const [];
    return [
      for (final o in tracks)
        if (o == t || o.sport == t.sport && (_shape(o)?.sameAs(shape) ?? false)) o,
    ];
  }

  Future<void> name(Track t, String name) async {
    final known = nameOf(t);
    known == null ? await _db.nameRoute(name, _shape(t)!.encode()) : await _db.renameRoute(known.id, name);
    await refresh();
  }

  Future<void> forgetName(Track t) async {
    if (nameOf(t) case final r?) await _db.trash(_db.knownRoutes, r.id, DateTime.now());
    await refresh();
  }

  /// Bez [range] sa trasa vráti celá.
  Future<void> trim(Track t, (int, int)? range) async {
    await Tracking.trim(status!.tracksDir, t.id, range);
    await refresh();
  }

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
