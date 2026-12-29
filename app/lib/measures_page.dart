import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'health.dart';
import 'settings_ui.dart';
import 'track_view.dart';
import 'ask_number.dart';

/// Všetky zapísané váhy a pás. Preklep sa dá opraviť týždeň dozadu, staršie merania sú len na pozretie.
class MeasuresPage extends StatefulWidget {
  const MeasuresPage(this.app, {super.key});

  final AppData app;

  @override
  State<MeasuresPage> createState() => _MeasuresPageState();
}

class _MeasuresPageState extends State<MeasuresPage> {
  BefittingDb get _db => widget.app.db;

  MeasureKind _kind = MeasureKind.weight;
  List<BodyMeasure>? _all;

  String get _unit => _kind == MeasureKind.weight ? 'kg' : 'cm';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await _db.measures(_kind, limit: 2000);
    if (mounted) setState(() => _all = all);
  }

  Future<void> _changed(Future<void> change) async {
    await change;
    widget.app.changed();
    await _load();
  }

  bool _fixable(BodyMeasure m) => !dayFromKey(m.day).isBefore(widget.app.today.subtract(const Duration(days: 7)));

  static String _date(BodyMeasure m) {
    final d = dayFromKey(m.day);
    return fullDate(d);
  }

  Future<void> _edit(BodyMeasure m) async {
    final v = await (_kind == MeasureKind.weight
        ? askNumber(context, title: tr('Váha {0}', [_date(m)]), unit: 'kg', value: m.value, min: 20, max: 400)
        : askNumber(context, title: tr('Pás {0}', [_date(m)]), unit: 'cm', value: m.value, min: 40, max: 250));
    if (v != null) await _changed(_db.fixMeasure(m.id, v));
  }

  Future<void> _delete(BodyMeasure m) async {
    final bar = ScaffoldMessenger.of(context);
    await _changed(_db.trash(_db.bodyMeasures, m.id, DateTime.now()));
    bar
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(tr('Meranie {0} je zmazané.', [_date(m)])),
          action: SnackBarAction(label: tr('Vrátiť'), onPressed: () => _changed(_db.restore(_db.bodyMeasures, m.id))),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => SettingsScaffold(tr('Zapísané merania'), [
    const SizedBox(height: 12),
    SegmentedButton<MeasureKind>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: MeasureKind.weight, label: Text(tr('Váha'))),
        ButtonSegment(value: MeasureKind.waist, label: Text(tr('Pás'))),
      ],
      selected: {_kind},
      onSelectionChanged: (s) {
        _kind = s.single;
        _load();
      },
    ),
    const SizedBox(height: 8),
    Text(tr('Opraviť alebo zmazať sa dá meranie za posledných 7 dní.'), style: body(14)),
    if (_all?.isEmpty ?? false)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(tr('Zatiaľ žiadne meranie.'), style: body(16)),
      ),
    for (final m in _all ?? const <BodyMeasure>[])
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(_date(m), style: body(16, weight: 600)),
        subtitle: m.source == RecordSource.health ? Text(Health.name, style: body(13)) : null,
        onTap: _fixable(m) ? () => _edit(m) : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${number(m.value)} ${tr(_unit)}', style: display(18)),
            if (_fixable(m))
              IconButton(
                tooltip: tr('Zmazať'),
                color: Palette.ink,
                onPressed: () => _delete(m),
                icon: const Icon(Icons.delete_outline_rounded),
              )
            else
              const SizedBox(width: 48),
          ],
        ),
      ),
  ]);
}
