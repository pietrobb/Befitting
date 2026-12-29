import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'day_map.dart';
import 'design.dart';
import 'pace_view.dart';
import 'track_view.dart';

/// Orezanie začiatku a konca, napríklad keď sa zabudlo ukončiť meranie (P9).
class TrimPage extends StatefulWidget {
  const TrimPage(this.app, this.track, {super.key});

  final AppData app;
  final Track track;

  @override
  State<TrimPage> createState() => _TrimPageState();
}

class _TrimPageState extends State<TrimPage> {
  late final _whole = widget.track.whole ?? widget.track;
  late final _base = MapBase(widget.app.dir.path);
  late var _range = RangeValues(_part(widget.track.startMs), _part(widget.track.endMs));
  late Track _kept = widget.track;
  bool _saving = false;

  int get _length => _whole.endMs - _whole.startMs;
  double _part(int ms) => (ms - _whole.startMs) / _length;
  int _ms(double part) => _whole.startMs + (part * _length).round();

  String _time(double part) => hourMinute(_whole.localStart.add(Duration(milliseconds: (part * _length).round())));

  Future<void> _save((int, int)? range) async {
    setState(() => _saving = true);
    await widget.app.movement.trim(widget.track, range);
    widget.app.changed();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final shown = _kept.path.length > 1;
    final cut = _kept.startMs != widget.track.startMs || _kept.endMs != widget.track.endMs;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.mintPage,
        foregroundColor: Palette.ink,
        title: Text(tr('Orezať trasu'), style: display(22, weight: 800)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: RouteMap(
                key: ValueKey(Palette.dark),
                [_whole, if (shown && _kept != _whole) _kept],
                base: _base,
                selected: shown ? _kept : null,
                onPick: (_) {},
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_time(_range.start)} – ${_time(_range.end)}, ${shown ? tr('{0}, {1} v pohybe', [kmText(_kept.distanceM), clock(_kept.pace.moving)]) : tr('bez trasy')}',
                    style: body(16, weight: 700),
                  ),
                  RangeSlider(
                    values: _range,
                    labels: RangeLabels(_time(_range.start), _time(_range.end)),
                    onChanged: _saving
                        ? null
                        : (r) {
                            // Aspoň minúta musí zostať.
                            if (_ms(r.end) - _ms(r.start) >= 60000) setState(() => _range = r);
                          },
                    onChangeEnd: (_) => setState(() => _kept = _whole.cut(_ms(_range.start), _ms(_range.end))),
                  ),
                  Text(
                    tr('Potiahnite začiatok alebo koniec. Odrezanú časť si appka pamätá, dá sa vrátiť.'),
                    style: body(13),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: _saving || !cut || !shown
                        ? null
                        : () => _save(_kept == _whole ? null : (_kept.startMs, _kept.endMs)),
                    child: Text(
                      tr('Uložiť orezanú trasu'),
                      style: body(17, weight: 700).copyWith(color: cut && shown ? Palette.onInk : null),
                    ),
                  ),
                  if (widget.track.whole != null)
                    TextButton(
                      onPressed: _saving ? null : () => _save(null),
                      child: Text(tr('Vrátiť celú trasu'), style: body(15, weight: 700)),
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
