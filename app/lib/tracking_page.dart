import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'day_map.dart';
import 'design.dart';
import 'goal_card.dart';
import 'sport.dart';
import 'track_art.dart';
import 'track_view.dart';
import 'tracking.dart';
import 'voice.dart';
import 'weight_row.dart';

/// Obrazovka Pohyb: vybraná trasa, stav sledovania a zoznam trás.
class TrackingPage extends StatefulWidget {
  const TrackingPage({super.key});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> with WidgetsBindingObserver {
  TrackingStatus? _status;
  List<Track> _tracks = const [];
  BatteryReport _battery = const BatteryReport();
  Timer? _timer;
  Voice? _voice;
  Future<BefittingDb>? _db;
  double? _weight;

  /// Energia trás, ktoré už sú v databáze.
  Map<Track, double?> _energy = const {};

  /// Najviac jedna hláška na obrazovke, `null` = ticho.
  String? _line;

  /// Trasa vybraná v zozname, `null` = najnovšia.
  String? _selected;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _scroll.dispose();
    _db?.then((db) => db.close());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      state == AppLifecycleState.resumed ? _resume() : _timer?.cancel();

  void _resume() {
    _timer?.cancel();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) => t.tick % 3 == 0 ? _refresh() : _refreshSteps());
  }

  /// Kroky každú sekundu, súbory trás stačí čítať redšie.
  Future<void> _refreshSteps() async {
    final status = await Tracking.status();
    if (mounted && _status != null) setState(() => _status = status);
  }

  Future<void> _refresh() async {
    final status = await Tracking.status();
    final tracks = await Tracking.tracks(status.tracksDir);
    final battery = await Tracking.battery(status.tracksDir);
    final voice = _voice ?? await _loadVoice(status);
    final db = await (_db ??= _openDb(status));
    final weight = await db.weightAt(DateTime.now().millisecondsSinceEpoch);
    final known = weight == _weight ? _energy : const <Track, double?>{};
    final energy = {
      for (final t in tracks) t: known.containsKey(t) && t.kind != null ? known[t] : await db.saveTrack(t),
    };
    if (!mounted) return;
    setState(() {
      _status = status;
      _tracks = tracks;
      _battery = battery;
      _voice ??= voice;
      _energy = energy;
      _weight = weight;
      _speak();
    });
  }

  Track? get _shown => _tracks.where((t) => t.id == _selected).firstOrNull ?? _tracks.firstOrNull;

  void _openMap(TrackingStatus s, List<Track> walks) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => DayMapPage(walks: walks, steps: s.stepsToday, base: MapBase(Directory(s.tracksDir).parent.path)),
    ),
  );

  static File _voiceMemory(TrackingStatus s) => File('${Directory(s.tracksDir).parent.path}/voice.json');

  static Future<BefittingDb> _openDb(TrackingStatus s) async {
    final db = BefittingDb.file(File('${Directory(s.tracksDir).parent.path}/befitting.db'));
    await db.purge(DateTime.now());
    await db.saveSteps({...s.stepDays}..remove(s.today)); // Dnešok sa ešte mení.
    return db;
  }

  Future<void> _setWeight(double kg) => _do(() async => (await _db!).setWeight(kg, DateTime.now()));

  static Future<Voice> _loadVoice(TrackingStatus s) async {
    final voice = Voice(await rootBundle.loadString('assets/voices/komornik.json'));
    final f = _voiceMemory(s);
    if (f.existsSync()) voice.restore(await f.readAsString());
    return voice;
  }

  /// Novú hlášku dostane len najnovšia trasa, prezeranie starých ich nemíňa.
  void _speak() {
    final (s, voice, shown) = (_status!, _voice!, _shown);
    final now = DateTime.now();
    final before = voice.memory;
    _line = voice.say(
      s.stoppedBySystem ? 'stopped ${now.year}-${now.month}-${now.day}' : shown?.id ?? '',
      cuesFor(s, shown, _tracks, now),
      now,
      fresh: s.stoppedBySystem || shown == _tracks.firstOrNull,
    );
    if (voice.memory != before) _voiceMemory(s).writeAsStringSync(voice.memory);
  }

  void _setDog(bool on) => setState(() {
    _voice!.hasDog = on;
    _voiceMemory(_status!).writeAsStringSync(_voice!.memory);
    _speak();
  });

  void _show(String? id) {
    _scroll.jumpTo(0);
    setState(() {
      _selected = id;
      _speak();
    });
  }

  Future<void> _do(Future<void> Function() action) async {
    await action();
    await _refresh();
  }

  Future<void> _goOut() async {
    final sport = await askSport(context);
    if (sport == null) return;
    final started = await Tracking.goOut(sport);
    if (started && mounted) _show(null);
    if (!started && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Najprv povoľte polohu.')));
    }
    await _refresh();
  }

  Future<void> _delete(Track t) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Zmazať trasu?'),
        content: const Text('Zo zoznamu zmizne hneď, z telefónu natrvalo do 30 dní.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Nechať')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Zmazať')),
        ],
      ),
    );
    if (!(yes ?? false)) return;
    await _do(() async {
      await (await _db!).trashTrack(t.id, DateTime.now());
      await Tracking.delete(t.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    if (s == null) return const Scaffold(backgroundColor: Palette.mint);
    final shown = _shown;
    final walks = walksOf(_tracks, s.today);
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Palette.mint,
        body: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  controller: _scroll,
                  physics: const ClampingScrollPhysics(),
                  child: Stack(
                    children: [
                      SizedBox(height: top + 322, width: double.infinity, child: _hero(s, shown, top)),
                      Container(
                        margin: EdgeInsets.only(top: top + 294),
                        constraints: BoxConstraints(minHeight: max(0, box.maxHeight - top - 294)),
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 14,
                          children: [
                            for (final p in s.problems) _problem(p),
                            GoalCard(_tracks, today: dayFromKey(s.today)),
                            if (s.stepsToday case final steps?) StepsToday(steps),
                            WalksToday(walks, onTap: () => _openMap(s, walks)),
                            if (shown == null)
                              Text('Zatiaľ žiadna trasa. Vyjdite von, zapíše sa sama.', style: body(17))
                            else
                              TrackDetail(
                                shown,
                                energyKcal: _energy[shown],
                                onWeight: _setWeight,
                                onDelete: () => _delete(shown),
                                onDecide: (keep) => _do(() => Tracking.decide(shown.id, keep: keep)),
                              ),
                            if (_line case final line?) Text(line, style: voice),
                            _switch(
                              'Zaznamenávať chôdzu automaticky',
                              s.enabled,
                              (on) => _do(() => Tracking.setEnabled(on)),
                            ),
                            WeightRow(_weight, onChanged: _setWeight),
                            _switch('Mám psa (komorník ho smie spomenúť)', _voice!.hasDog, _setDog),
                            if (_tracks.length > 1) ...[
                              Text('Všetky trasy', style: display(20)),
                              for (final t in _tracks) TrackRow(t, selected: t == shown, onTap: () => _show(t.id)),
                            ],
                            Text(
                              'Batéria: záznam ${_percent(_battery.activePercentPerHour, 'za hodinu')}, '
                              'pokoj ${_percent(_battery.idlePercentPerDay, 'za deň')}\n${s.phone}',
                              style: body(13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _goOutBar(s),
          ],
        ),
      ),
    );
  }

  Widget _hero(TrackingStatus s, Track? shown, double top) => ClipRect(
    child: Stack(
      children: [
        if (shown != null && shown.hasRoute)
          Positioned(
            left: 50,
            right: 50,
            top: top + 142,
            bottom: 56,
            child: Semantics(
              label: 'Tvar trasy',
              child: CustomPaint(painter: RoutePainter(shown)),
            ),
          ),
        Positioned(
          left: 20,
          right: 8,
          top: top + 12,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  shown == null ? 'Pohyb' : trackTitle(shown),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: display(26, weight: 800),
                ),
              ),
              IconButton(
                onPressed: Tracking.share,
                tooltip: 'Zdieľať trasy a denník',
                color: Palette.ink,
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          top: top + 62,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Icon(Icons.circle, size: 10, color: _stateColor(s)),
                  Flexible(child: Text(s.headline, style: body(14, weight: 600))),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  static Color _stateColor(TrackingStatus s) => switch (s) {
    _ when s.recording => Palette.tomato,
    _ when !s.enabled || s.stoppedBySystem => Palette.mustard,
    _ => Palette.hillGreen,
  };

  Widget _problem(TrackingProblem p) => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
    constraints: const BoxConstraints(minHeight: 64),
    decoration: BoxDecoration(color: Palette.tomatoTint, borderRadius: BorderRadius.circular(20)),
    child: Row(
      spacing: 10,
      children: [
        Expanded(child: Text(p.text, style: body(15, weight: 600))),
        if (p.fix case final fix?)
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => _do(() => Tracking.fix(fix)),
            child: Text('Opraviť', style: body(15, weight: 700).copyWith(color: Colors.white)),
          ),
      ],
    ),
  );

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) => Material(
    color: Palette.field,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      activeTrackColor: Palette.hillGreen,
      title: Text(label, style: body(15, weight: 600)),
      value: value,
      onChanged: onChanged,
    ),
  );

  Widget _goOutBar(TrackingStatus s) => ColoredBox(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(58),
            backgroundColor: s.recording ? Palette.mustard : Palette.mint,
            foregroundColor: Palette.ink,
          ),
          onPressed: s.recording ? () => _do(Tracking.stop) : _goOut,
          icon: Icon(s.recording ? Icons.stop_rounded : Icons.directions_walk, size: 24),
          label: Text(s.recording ? 'Ukončiť zaznamenávanie' : 'Idem von', style: body(18, weight: 700)),
        ),
      ),
    ),
  );

  static String _percent(double? v, String per) => v == null ? 'zatiaľ málo dát' : '${number(v)} % $per';
}
