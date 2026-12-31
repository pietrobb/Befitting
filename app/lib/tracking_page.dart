import 'dart:async';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';
import 'app_menu.dart';
import 'day_bar.dart';
import 'design.dart';
import 'goal_card.dart';
import 'history_page.dart';
import 'manual_page.dart';
import 'movement.dart';
import 'routes_page.dart';
import 'sport.dart';
import 'track_art.dart';
import 'track_view.dart';
import 'tracking.dart';
import 'tracking_settings_page.dart';
import 'voice.dart';

/// Opýta sa, čím sa ide, a začne zaznamenávať.
Future<void> goOut(BuildContext context, AppData app) async {
  final sport = await askSport(context);
  if (sport == null) return;
  final started = await Tracking.goOut(sport);
  if (started) app.showDay(null);
  if (!started && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Najprv povoľte polohu.'))));
  }
  await app.movement.refresh();
}

/// Obrazovka Pohyb: jeden deň, jeho trasy a týždeň, do ktorého patrí.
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

  /// Trasa, za ktorú sú čísla. Keď v prezeranom dni nie je, platí celý deň a kreslí sa posledná.
  String? _picked;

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

  Future<void> _do(Future<void> Function() action) async {
    await action();
    await _movement.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final s = _movement.status;
      if (s == null) return Scaffold(backgroundColor: Palette.mintPage);
      final day = _app.day;
      final today = day == _app.today;
      final tracks = _movement.tracksOn(day);
      final walks = [...tracks.where((t) => t.outside)];
      final picked = walks.length > 1 ? walks.where((t) => t.id == _picked).firstOrNull : null;
      final line = _line(s, tracks);
      final top = MediaQuery.paddingOf(context).top;
      final switcher = today && walks.length > 1 ? 44.0 : 0.0;
      final hero = top + (walks.isNotEmpty ? 322.0 + switcher : (today ? 150.0 : 108.0));
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: Palette.overlay,
        child: Scaffold(
          backgroundColor: Palette.mintPage,
          body: SafeArea(
            top: false,
            bottom: false,
            child: Column(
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
                              child: _hero(s, walks, picked, top, today: today),
                            ),
                            Container(
                              margin: EdgeInsets.only(top: hero - 28),
                              constraints: BoxConstraints(minHeight: max(0, box.maxHeight - hero + 28)),
                              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                              decoration: BoxDecoration(
                                color: Palette.surface,
                                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 14,
                                children: [
                                  if (today)
                                    for (final p in s.problems) ProblemRow(p, () => _do(() => fixProblem(context, p))),
                                  if (today && !s.enabled)
                                    Notice(
                                      tr('Chôdza sa nezaznamenáva sama a kroky sa nerátajú.'),
                                      action: tr('Zapnúť automatické sledovanie'),
                                      onAction: () => _do(() => Tracking.setEnabled(true)),
                                    ),
                                  if (tracks.isEmpty)
                                    Text(
                                      today
                                          ? tr('Zatiaľ žiadna trasa. Vyjdite von, zapíše sa sama.')
                                          : tr('V tento deň nie je žiadna trasa.'),
                                      style: body(17),
                                    ),
                                  DaySummary(
                                    picked == null ? tracks : [picked],
                                    title: picked == null ? tr('Celý deň') : _titleOf(picked),
                                    wholeDay: picked == null,
                                    energy: _movement.energy,
                                    steps: picked == null ? _movement.stepsOn(day) : _stepsOf(picked),
                                    onWeight: _movement.setWeight,
                                  ),
                                  for (final t in tracks)
                                    TrackRow(
                                      t,
                                      name: _movement.nameOf(t)?.name,
                                      selected: t == picked,
                                      onTap: () => _open(t),
                                    ),
                                  if (line != null) Text(line, style: voice),
                                  GoalCard(_movement.tracks, day: day, today: _app.today, onDay: _app.showDay),
                                  _link(Icons.edit_note_rounded, tr('Pridať pohyb ručne'), () => ManualPage(_app)),
                                  if (_movement.tracks.isNotEmpty)
                                    _link(
                                      Icons.format_list_bulleted_rounded,
                                      tr('Všetky trasy'),
                                      () => HistoryPage(_app),
                                    ),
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
        ),
      );
    },
  );

  String _titleOf(Track t) =>
      '${_movement.nameOf(t)?.name ?? trackTitle(t)} ${hourMinute(t.localStart)} – ${hourMinute(t.localStart.add(t.duration))}';

  static int? _stepsOf(Track t) => t.sport == Sport.walk && t.byHand == null ? t.steps : null;

  Widget _link(IconData icon, String label, Widget Function() page) => Material(
    color: Palette.mintTint,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page())),
      leading: Icon(icon, color: Palette.ink),
      title: Text(label, style: body(15, weight: 600)),
      trailing: Icon(Icons.chevron_right_rounded, color: Palette.ink),
    ),
  );

  /// Tvar jednej trasy dňa, medzi viacerými sa prepína. Spolu by sa prekrývali a vzdialené by boli len bodky.
  /// Ťuknutím sa otvorí mapa s podrobnosťami toho, čo je vybrané.
  Widget _hero(TrackingStatus s, List<Track> walks, Track? picked, double top, {required bool today}) {
    final shown = picked ?? walks.lastOrNull;
    final many = walks.length > 1;
    Widget chip(Track? t) => TrackChip(
      t == null ? tr('Celý deň') : hourMinute(t.localStart),
      icon: t == null ? null : sportIcon(t.sport),
      color: Palette.surface,
      selected: t == picked,
      onTap: () => setState(() => _picked = t?.id),
    );
    return ClipRect(
      child: Stack(
        children: [
          if (shown != null) ...[
            Positioned(
              left: 50,
              right: 50,
              top: top + (today && many ? 172 : 128),
              bottom: 70,
              child: CustomPaint(painter: RoutePainter([shown])),
            ),
            Positioned.fill(
              child: Semantics(
                button: true,
                label: tr('Mapa a podrobnosti dňa'),
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _open(many ? picked : shown)),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 38,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      many && picked == null
                          ? _pill(Icon(sportIcon(shown.sport), size: 18), hourMinute(shown.localStart))
                          : const SizedBox(),
                      Flexible(child: _pill(const Icon(Icons.map_outlined, size: 18), tr('Mapa a podrobnosti'))),
                    ],
                  ),
                ),
              ),
            ),
          ],
          Positioned(
            left: 8,
            right: 8,
            top: top + 8,
            child: DayBar(_app, actions: [AppMenu(_app)]),
          ),
          if (today)
            Positioned(
              left: 20,
              right: 20,
              top: top + 68,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _pill(Icon(Icons.circle, size: 10, color: _stateColor(s)), s.headline),
                    if (s.recording && s.heart.name != null)
                      _pill(
                        Icon(Icons.favorite_rounded, size: 18, color: Palette.tomato, semanticLabel: tr('Tep')),
                        s.heart.bpm == null ? '–' : '${s.heart.bpm}',
                      ),
                  ],
                ),
              ),
            ),
          if (many)
            Positioned(
              left: 0,
              right: 0,
              top: top + (today ? 108 : 64),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                child: Row(children: [chip(null), ...walks.map(chip)]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _pill(Widget icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(18)),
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

  Widget _goOutBar(TrackingStatus s) => ColoredBox(
    color: Palette.surface,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(58),
          backgroundColor: s.recording ? Palette.mustard : Palette.mint,
          foregroundColor: Palette.onAccent,
        ),
        onPressed: s.recording ? () => _do(Tracking.stop) : () => goOut(context, _app),
        icon: Icon(s.recording ? Icons.stop_rounded : Icons.directions_walk, size: 24),
        label: Text(
          s.recording ? tr('Ukončiť zaznamenávanie') : tr('Idem von'),
          style: body(18, weight: 700).copyWith(color: Palette.onAccent),
        ),
      ),
    ),
  );
}
