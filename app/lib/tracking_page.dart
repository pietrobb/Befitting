import 'dart:async';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';
import 'day_bar.dart';
import 'design.dart';
import 'goal_card.dart';
import 'history_page.dart';
import 'movement.dart';
import 'routes_page.dart';
import 'sport.dart';
import 'track_art.dart';
import 'track_view.dart';
import 'tracking.dart';
import 'voice.dart';
import 'weight_row.dart';

/// Obrazovka Pohyb: jeden deň, jeho trasy a týždeň, do ktorého patrí. Nastavenie sledovania je len pri dnešku.
class TrackingPage extends StatefulWidget {
  const TrackingPage(this.app, {super.key});

  final AppData app;

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> with WidgetsBindingObserver {
  Timer? _timer;
  AppData get _app => widget.app;
  Movement get _movement => _app.movement;
  late final _changes = Listenable.merge([_app, _movement]);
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
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      state == AppLifecycleState.resumed ? _resume() : _timer?.cancel();

  void _resume() {
    _timer?.cancel();
    _movement.refresh();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (t) => t.tick % 3 == 0 ? _movement.poll() : _movement.refreshSteps(),
    );
  }

  void _open([Track? t]) => RoutesPage.open(context, _app, _app.day, t);

  /// Hláška o poslednej trase dňa. Novú dostane len dnešná, prezeranie starých ich nemíňa.
  String? _line(TrackingStatus s, List<Track> tracks) {
    final now = DateTime.now();
    final last = tracks.lastOrNull;
    final today = _app.day == _app.today;
    if (!today && last == null) return null;
    final stopped = today && s.stoppedBySystem;
    final voice = _app.voice;
    final before = voice.memory;
    final line = voice.say(
      stopped ? 'stopped ${now.year}-${now.month}-${now.day}' : last?.id ?? '',
      stopped || last != null ? cuesFor(stopped ? s : const TrackingStatus({}), last, _movement.tracks, now) : const [],
      now,
      fresh: today,
    );
    if (voice.memory != before) _app.saveVoice();
    return line;
  }

  void _setDog(bool on) => setState(() {
    _app.voice.hasDog = on;
    _app.saveVoice();
  });

  Future<void> _do(Future<void> Function() action) async {
    await action();
    await _movement.refresh();
  }

  Future<void> _goOut() async {
    final sport = await askSport(context);
    if (sport == null) return;
    final started = await Tracking.goOut(sport);
    if (started) _app.showDay(null);
    if (!started && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Najprv povoľte polohu.')));
    }
    await _movement.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final s = _movement.status;
      if (s == null) return const Scaffold(backgroundColor: Palette.mint);
      final day = _app.day;
      final today = day == _app.today;
      final tracks = _movement.tracksOn(day);
      final walks = [...tracks.where((t) => t.outside)];
      final line = _line(s, tracks);
      final top = MediaQuery.paddingOf(context).top;
      final hero = top + (walks.isNotEmpty ? 322.0 : (today ? 150.0 : 108.0));
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: Palette.mint,
          body: Column(
            children: [
              Expanded(
                child: DaySwipe(
                  _app,
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      controller: _scroll,
                      physics: const ClampingScrollPhysics(),
                      child: Stack(
                        children: [
                          SizedBox(
                            height: hero,
                            width: double.infinity,
                            child: _hero(s, walks, top, today: today),
                          ),
                          Container(
                            margin: EdgeInsets.only(top: hero - 28),
                            constraints: BoxConstraints(minHeight: max(0, box.maxHeight - hero + 28)),
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 14,
                              children: [
                                if (today)
                                  for (final p in s.problems) _problem(p),
                                if (tracks.isEmpty)
                                  Text(
                                    today
                                        ? 'Zatiaľ žiadna trasa. Vyjdite von, zapíše sa sama.'
                                        : 'V tento deň nie je žiadna trasa.',
                                    style: body(17),
                                  ),
                                DaySummary(
                                  tracks,
                                  energy: _movement.energy,
                                  steps: _movement.stepsOn(day),
                                  onWeight: _movement.setWeight,
                                ),
                                for (final t in tracks) TrackRow(t, selected: false, onTap: () => _open(t)),
                                if (line != null) Text(line, style: voice),
                                GoalCard(_movement.tracks, day: day, today: _app.today, onDay: _app.showDay),
                                if (_movement.tracks.isNotEmpty) _all(),
                                if (today) ..._setup(s),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _goOutBar(s),
            ],
          ),
        ),
      );
    },
  );

  Widget _all() => Material(
    color: Palette.mintTint,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HistoryPage(_app))),
      leading: const Icon(Icons.format_list_bulleted_rounded, color: Palette.ink),
      title: Text('Všetky trasy', style: body(15, weight: 600)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Palette.ink),
    ),
  );

  List<Widget> _setup(TrackingStatus s) => [
    _switch('Zaznamenávať chôdzu automaticky', s.enabled, (on) => _do(() => Tracking.setEnabled(on))),
    WeightRow(_movement.weight, onChanged: _movement.setWeight),
    _switch('Mám psa (komorník ho smie spomenúť)', _app.voice.hasDog, _setDog),
    Text(
      'Batéria: záznam ${_percent(_movement.battery.activePercentPerHour, 'za hodinu')}, '
      'pokoj ${_percent(_movement.battery.idlePercentPerDay, 'za deň')}\n${s.phone}',
      style: body(13),
    ),
  ];

  /// Tvar všetkých trás dňa. Ťuknutím sa otvorí mapa s podrobnosťami.
  Widget _hero(TrackingStatus s, List<Track> walks, double top, {required bool today}) => ClipRect(
    child: Stack(
      children: [
        if (walks.isNotEmpty) ...[
          Positioned(
            left: 50,
            right: 50,
            top: top + 128,
            bottom: 70,
            child: CustomPaint(painter: RoutePainter(walks)),
          ),
          Positioned.fill(
            child: Semantics(
              button: true,
              label: 'Mapa a podrobnosti dňa',
              child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _open),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 38,
            child: IgnorePointer(
              child: ExcludeSemantics(child: _pill(const Icon(Icons.map_outlined, size: 18), 'Mapa a podrobnosti')),
            ),
          ),
        ],
        Positioned(
          left: 8,
          right: 8,
          top: top + 8,
          child: DayBar(
            _app,
            actions: [
              IconButton(
                onPressed: Tracking.share,
                tooltip: 'Zdieľať trasy a denník',
                color: Palette.ink,
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
        ),
        if (today)
          Positioned(
            left: 20,
            right: 20,
            top: top + 68,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _pill(Icon(Icons.circle, size: 10, color: _stateColor(s)), s.headline),
            ),
          ),
      ],
    ),
  );

  Widget _pill(Widget icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        icon,
        Flexible(child: Text(text, style: body(14, weight: 600))),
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
  );

  static String _percent(double? v, String per) => v == null ? 'zatiaľ málo dát' : '${number(v)} % $per';
}
