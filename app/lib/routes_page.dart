import 'dart:async';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'day_bar.dart';
import 'day_map.dart';
import 'design.dart';
import 'manual_page.dart';
import 'pace_view.dart';
import 'same_route.dart';
import 'split_page.dart';
import 'sport.dart';
import 'track_view.dart';
import 'trim_page.dart';

/// Mapa a podrobnosti jedného dňa. Prepína sa medzi celým dňom a jeho trasami.
class RoutesPage extends StatefulWidget {
  const RoutesPage(this.app, {required this.day, this.track, super.key});

  final AppData app;
  final DateTime day;

  /// Trasa vybraná na začiatku, `null` = celý deň.
  final String? track;

  static Future<void> open(BuildContext context, AppData app, DateTime day, [Track? track]) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => RoutesPage(app, day: day, track: track?.id),
    ),
  );

  @override
  State<RoutesPage> createState() => _RoutesPageState();
}

class _RoutesPageState extends State<RoutesPage> {
  late final _movement = widget.app.movement;
  late final _base = MapBase(widget.app.dir.path);
  late String? _picked = widget.track;
  bool _wide = false;
  Timer? _timer;
  final _chips = <String?, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _movement.poll();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_movement.status?.recording ?? false) _movement.poll();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pick(String? id) {
    setState(() => _picked = id);
    if (_chips[id]?.currentContext case final chip?) {
      Scrollable.ensureVisible(chip, alignment: 0.5, duration: const Duration(milliseconds: 250));
    }
  }

  Future<void> _delete(Track t) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Zmazať trasu?')),
        content: Text(tr('Zo zoznamu zmizne hneď, z telefónu natrvalo do 30 dní.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Nechať'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Zmazať'))),
        ],
      ),
    );
    if (!(yes ?? false)) return;
    await _movement.delete(t);
    if (!mounted) return;
    if (_movement.tracksOn(widget.day).isEmpty) return Navigator.pop(context);
    _pick(null);
  }

  Future<void> _push(Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  List<(IconData, String, VoidCallback)> _edits(Track t) => [
    if (t.byHand != null) (Icons.edit_outlined, tr('Opraviť údaje'), () => _push(ManualPage(widget.app, track: t))),
    if (t.kind == TrackKind.walk && t.outside) ...[
      (Icons.content_cut_rounded, tr('Orezať trasu'), () => _push(TrimPage(widget.app, t))),
      if (SplitPage.possible(t))
        (Icons.call_split_rounded, tr('Rozdeliť na dve'), () => _push(SplitPage(widget.app, t))),
      if (t.group != null)
        (
          Icons.merge_rounded,
          tr('Spojiť rozdelené časti'),
          () async {
            await _movement.join(t);
            widget.app.changed();
          },
        ),
    ],
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _movement,
    builder: (context, _) {
      final (day, today) = (widget.day, widget.app.today);
      final tracks = _movement.tracksOn(day);
      final walks = [...tracks.where((t) => t.outside)];
      final shown = tracks.length == 1 ? tracks.first : tracks.where((t) => t.id == _picked).firstOrNull;
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Palette.mint,
          foregroundColor: Palette.ink,
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dayName(day, today), style: display(22, weight: 800).copyWith(height: 1.1)),
              Text(dayDate(day, today), style: body(13, weight: 600)),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (walks.isNotEmpty) Expanded(flex: 4, child: _map(walks, shown)),
              if (tracks.length > 1) _switcher(tracks, shown),
              if (!_wide || walks.isEmpty)
                Expanded(
                  flex: 5,
                  child: ListView(
                    key: ValueKey(shown?.id),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    children: [
                      if (shown == null) ..._wholeDay(tracks, walks) else ..._one(shown),
                      if (walks.isNotEmpty) ...[const SizedBox(height: 14), _baseSwitch()],
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  List<Widget> _wholeDay(List<Track> tracks, List<Track> walks) => [
    DaySummary(tracks, energy: _movement.energy, steps: _movement.stepsOn(widget.day), onWeight: _movement.setWeight),
    const SizedBox(height: 14),
    if (walks.isNotEmpty) PaceLegend([...tracks.where((t) => t.kind != TrackKind.ask)]),
    for (final t in tracks)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TrackRow(t, name: _movement.nameOf(t)?.name, selected: false, onTap: () => _pick(t.id)),
      ),
  ];

  List<Widget> _one(Track t) => [
    Text(_movement.nameOf(t)?.name ?? trackTitle(t), style: display(20)),
    TrackDetail(
      t,
      energyKcal: _movement.energy[t],
      onWeight: _movement.setWeight,
      onDelete: () => _delete(t),
      edits: _edits(t),
      onDecide: (keep) => _movement.decide(t, keep: keep),
    ),
    SameRouteCard(widget.app, t, onOpen: (o) => RoutesPage.open(context, widget.app, o.day, o)),
  ];

  Widget _map(List<Track> walks, Track? shown) => Stack(
    fit: StackFit.expand,
    children: [
      RouteMap(key: ValueKey(_base.enabled), walks, base: _base, selected: shown, onPick: (t) => _pick(t?.id)),
      Positioned(
        right: 12,
        top: 12,
        child: RoundButton(
          _wide ? Icons.close_fullscreen_rounded : Icons.open_in_full_rounded,
          _wide ? tr('Zmenšiť mapu') : tr('Zväčšiť mapu'),
          () => setState(() => _wide = !_wide),
        ),
      ),
      Positioned(
        left: 0,
        bottom: 0,
        child: ColoredBox(
          color: Colors.white70,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text('© OpenStreetMap, OpenMapTiles, OpenFreeMap', style: body(10)),
          ),
        ),
      ),
    ],
  );

  Widget _switcher(List<Track> tracks, Track? shown) {
    Widget chip(String? id, String label, [IconData? icon]) => Padding(
      key: _chips.putIfAbsent(id, GlobalKey.new),
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: shown?.id == id,
        showCheckmark: false,
        avatar: icon == null ? null : Icon(icon, size: 18, color: shown?.id == id ? Colors.white : Palette.ink),
        label: Text(label, style: body(14, weight: 700).copyWith(color: shown?.id == id ? Colors.white : null)),
        selectedColor: Palette.ink,
        backgroundColor: Palette.mintTint,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        onSelected: (_) => _pick(id),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 6, 12, 2),
      child: Row(
        children: [
          chip(null, tr('Celý deň')),
          for (final t in tracks)
            chip(t.id, hourMinute(t.localStart), t.hasRoute ? sportIcon(t.sport) : Icons.home_rounded),
        ],
      ),
    );
  }

  Widget _baseSwitch() => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    activeTrackColor: Palette.hillGreen,
    title: Text(tr('Mapový podklad z internetu'), style: body(15, weight: 600)),
    subtitle: Text(tr('Server mapy uvidí približnú oblasť, trasu nie.'), style: body(13)),
    value: _base.enabled,
    onChanged: (on) => setState(() => _base.enabled = on),
  );
}
