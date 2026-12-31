import 'dart:async';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/foundation.dart';

import 'terrain.dart';
import 'tracking.dart';

/// Trasy, kroky a stav sledovania, spoločné pre všetky obrazovky.
class Movement extends ChangeNotifier {
  Movement(this._db, {Terrain? terrain}) : _terrain = terrain ?? Terrain();

  final BefittingDb _db;
  final Terrain _terrain;

  /// `null`, kým sa nič nenačítalo.
  TrackingStatus? status;

  /// Od najnovšej.
  List<Track> tracks = const [];
  BatteryReport battery = (activePercentPerHour: null, idlePercentPerDay: null);
  double? weight;

  /// Energia trás, `null` bez váhy.
  Map<Track, double?> energy = const {};

  Profile? _profile;

  /// Odhad energie trasy podľa tepu, len na porovnanie. `null`, keď tep alebo údaje o používateľovi nestačia.
  double? heartEnergyOf(Track t) {
    if (t.heart case final h?) {
      if (_profile case Profile(:final sex?, :final birthYear?, :final heightCm?) when weight != null) {
        final age = t.localStart.year - birthYear;
        return heartKcal(
          h,
          duration: t.duration,
          sex: sex,
          weightKg: weight!,
          age: age,
          restingPerDay: restingKcal(sex, weightKg: weight!, heightCm: heightCm, age: age),
        );
      }
    }
    return null;
  }

  Map<String, int> _steps = const {};

  /// Údaje z Health Connect podľa dní, prázdne bez súhlasu používateľa.
  Map<DateTime, HealthDay> health = const {};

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
      final profile = await _db.profile();
      final known = w == weight ? energy : const <Track, double?>{};
      final saved = await _db.saveTracks([
        for (final t in found)
          if (t.kind == null || !known.containsKey(t)) t,
      ]);
      final e = {for (final t in found) t: saved.containsKey(t) ? saved[t] : known[t]};
      _steps = {...await _db.steps(), ...s.stepDays};
      health = await _db.healthByDay();
      final named = await _db.namedRoutes();
      if (!listEquals(named, _named)) _names.clear();
      _named = named;
      _shapes.removeWhere((t, _) => !found.contains(t));
      _names.removeWhere((t, _) => !found.contains(t));
      status = s;
      tracks = found;
      battery = b;
      weight = w;
      _profile = profile;
      energy = e;
      notifyListeners();
      unawaited(_terrain.fill(s.tracksDir, found).then((changed) => changed ? refresh() : null));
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

  /// Energia pohybu dňa navyše oproti pokoju.
  double energyOn(DateTime day) => tracksOn(day).fold(0, (s, t) => s + (t.hasDistance ? energy[t] ?? 0 : 0));

  /// Všetky kroky dňa, aj mimo trás. `null`, keď ich nemal kto rátať.
  int? stepsOn(DateTime day) =>
      moreSteps(dayKey(day) == status?.today ? status!.stepsToday : _steps[dayKey(day)], health[day]?.steps);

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

  /// Rozdelí trasu na dve. Druhá časť vznikne skôr, aby pád uprostred nič nestratil.
  Future<void> split(Track t, int atMs) async {
    final dir = status!.tracksDir;
    final (first, second) = splitTrack(await Tracking.read(dir, t.id), t, atMs);
    await Tracking.write(dir, newId(), second);
    await Tracking.write(dir, t.id, first);
    await refresh();
  }

  /// Spojí všetky časti rozdelenej trasy späť do pôvodného záznamu.
  Future<void> join(Track t) async {
    final parts = [...tracks.where((o) => o.group == t.group)];
    for (final o in parts.where((o) => o.id != t.id)) {
      await _db.trashTrack(o.id, DateTime.now());
      await Tracking.delete(o.id);
    }
    final dir = status!.tracksDir;
    await Tracking.write(dir, t.id, joinTrack(await Tracking.read(dir, t.id), parts));
    await refresh();
  }

  /// Uloží pohyb zapísaný ručne, s [id] opraví starší zápis.
  Future<void> saveByHand(String text, {String? id}) async {
    await Tracking.write((status ?? await Tracking.status()).tracksDir, id ?? newId(), text);
    await refresh();
  }

  /// Záznam aj súbor pôjdu do koša. Bežiaci záznam sa nemaže.
  Future<void> delete(Track t) async {
    if (t.kind == null) return;
    final now = DateTime.now();
    await _db.trashTrack(t.id, now);
    await Tracking.trash(status!.tracksDir, t.id, now);
    await refresh();
  }

  /// Vráti trasu zmazanú vo chvíli [at]. Súbor ide prvý, bez neho by záznam v databáze nemal čo ukázať.
  Future<void> restore(Track t, DateTime at) async {
    await Tracking.untrash((status ?? await Tracking.status()).tracksDir, t.id, at);
    await _db.restoreTrack(t.id);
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
