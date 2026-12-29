import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'day_map.dart';
import 'design.dart';
import 'pace_view.dart';
import 'track_view.dart';

/// Rozdelenie jedného záznamu na dve trasy, napríklad cesta tam a cesta späť (P9).
class SplitPage extends StatefulWidget {
  const SplitPage(this.app, this.track, {super.key});

  final AppData app;
  final Track track;

  /// Každá časť musí mať aspoň minútu.
  static const _least = 60000;
  static bool possible(Track t) => t.endMs - t.startMs > 2 * _least;

  @override
  State<SplitPage> createState() => _SplitPageState();
}

class _SplitPageState extends State<SplitPage> {
  Track get _track => widget.track;
  late final _base = MapBase(widget.app.dir.path);
  late double _at = _start();
  late (Track, Track) _parts = _cut();
  bool _saving = false;

  double get _from => (_track.startMs + SplitPage._least).toDouble();
  double get _to => (_track.endMs - SplitPage._least).toDouble();

  /// Najdlhšia zastávka, tam sa trasa delí najčastejšie. Bez zastávky polovica.
  double _start() {
    final stops = [..._track.pace.stops]..sort((a, b) => (b.toMs - b.fromMs).compareTo(a.toMs - a.fromMs));
    final middle = (_track.startMs + _track.endMs) / 2;
    return (stops.isEmpty ? middle : (stops.first.fromMs + stops.first.toMs) / 2).clamp(_from, _to);
  }

  (Track, Track) _cut() => (_track.cut(_track.startMs, _at.round()), _track.cut(_at.round(), _track.endMs));

  String get _time => hourMinute(_track.localStart.add(Duration(milliseconds: _at.round() - _track.startMs)));

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.app.movement.split(_track, _at.round());
    widget.app.changed();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final (a, b) = _parts;
    final good = a.path.length > 1 && b.path.length > 1;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.mintPage,
        foregroundColor: Palette.ink,
        title: Text(tr('Rozdeliť trasu'), style: display(22, weight: 800)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: RouteMap(
                key: ValueKey(Palette.dark),
                good ? [a, b] : [_track],
                base: _base,
                selected: good ? a : null,
                onPick: (_) {},
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tr('Rozdeliť o {0}', [_time]), style: body(16, weight: 700)),
                  Text(
                    tr('Prvá časť {0} za {1}, druhá {2} za {3}.', [
                      kmText(a.distanceM),
                      clock(a.pace.moving),
                      kmText(b.distanceM),
                      clock(b.pace.moving),
                    ]),
                    style: body(14),
                  ),
                  Slider(
                    value: _at,
                    min: _from,
                    max: _to,
                    label: _time,
                    semanticFormatterCallback: (_) => _time,
                    onChanged: _saving ? null : (v) => setState(() => _at = v),
                    onChangeEnd: (_) => setState(() => _parts = _cut()),
                  ),
                  Text(tr('Časti sa dajú kedykoľvek spojiť späť.'), style: body(13)),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: _saving || !good ? null : _save,
                    child: Text(
                      tr('Rozdeliť na dve trasy'),
                      style: body(17, weight: 700).copyWith(color: good ? Palette.onInk : null),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
