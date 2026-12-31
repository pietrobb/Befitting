import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'ask_number.dart';
import 'charts.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'stats_page.dart';
import 'track_view.dart';
import 'weigh_page.dart';

String _unitOf(MeasureKind kind) => kind == MeasureKind.weight ? 'kg' : 'cm';

/// Hodnota platná v dni [day]. Keď sa v ten deň nemeralo, je zo skoršieho dňa a má pred sebou ≈.
String measureText(BodyMeasure m, DateTime day) =>
    '${m.day == dayKey(day) ? '' : '≈ '}${number(m.value)} ${tr(_unitOf(m.kind))}';

/// Graf a zoznam zapísaných váh a pása. Preklep sa dá opraviť týždeň dozadu, staršie merania sú len na pozretie.
class MeasuresPage extends StatefulWidget {
  const MeasuresPage(this.app, {this.day, super.key});

  final AppData app;

  /// Prezeraný deň: jeho hodnota je hore a v grafe je vyznačený. `null` = nezáleží na dni.
  final DateTime? day;

  @override
  State<MeasuresPage> createState() => _MeasuresPageState();
}

class _MeasuresPageState extends State<MeasuresPage> {
  BefittingDb get _db => widget.app.db;

  MeasureKind _kind = MeasureKind.weight;
  var _period = StatsPeriod.month;
  List<BodyMeasure>? _all;
  BodyMeasure? _onDay;
  ({DateTime from, DateTime to, Map<DateTime, double> dots, Map<DateTime, double> line})? _chart;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (kind, period, today) = (_kind, _period, widget.app.today);
    final day = widget.day ?? today;
    // Dávny deň je v strede grafu, aby bolo vidno aj to, čo prišlo po ňom.
    final after = day.add(Duration(days: period.days ~/ 2));
    final to = after.isBefore(today) ? after : today;
    final from = to.subtract(Duration(days: period.days - 1));
    // Priemer prvého dňa potrebuje aj týždeň pred ním.
    final byDay = await _db.measuresByDay(kind, from.subtract(const Duration(days: 6)), to);
    Map<DateTime, double> inside(Map<DateTime, double> all) => {
      for (final MapEntry(:key, :value) in all.entries)
        if (!key.isBefore(from)) key: value,
    };
    final onDay = await _db.lastMeasure(kind, dayKey(day));
    final all = await _db.measures(kind, limit: 2000);
    if (!mounted || kind != _kind || period != _period) return;
    setState(() {
      _all = all;
      _onDay = onDay;
      _chart = (
        from: from,
        to: to,
        dots: inside(byDay),
        line: inside(kind == MeasureKind.weight ? weightTrend(byDay) : byDay),
      );
    });
  }

  Future<void> _weigh() async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => WeighPage(widget.app)));
    await _load();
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
    if (widget.day case final day?) ...[
      if (_onDay case final m?) ...[
        const SizedBox(height: 16),
        Text(fullDate(day), style: body(15, weight: 600)),
        Text(measureText(m, day), style: display(38, weight: 800)),
      ],
      if (day == widget.app.today && _kind == MeasureKind.weight) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          style: outlined,
          onPressed: _weigh,
          child: Text(tr('Zadať váhu'), style: body(16, weight: 700)),
        ),
      ],
    ],
    if (_all?.isNotEmpty ?? false) ..._graph(),
    const SizedBox(height: 16),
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
        subtitle: m.source == RecordSource.health ? Text('Health Connect', style: body(13)) : null,
        onTap: _fixable(m) ? () => _edit(m) : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${number(m.value)} ${tr(_unitOf(_kind))}', style: display(18)),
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

  List<Widget> _graph() {
    final (:from, :to, :dots, :line) = _chart!;
    final now = DateTime.now();
    final weight = _kind == MeasureKind.weight;
    return [
      const SizedBox(height: 16),
      SegmentedButton<StatsPeriod>(
        showSelectedIcon: false,
        segments: [for (final p in StatsPeriod.values) ButtonSegment(value: p, label: Text(tr(p.label)))],
        selected: {_period},
        onSelectionChanged: (s) {
          _period = s.single;
          _load();
        },
      ),
      const SizedBox(height: 12),
      if (dots.isEmpty) ...[
        if (weight) Text(tr('V tomto období nie je žiadne váženie.'), style: body(15)),
      ] else ...[
        TrendChart(
          from: from,
          to: to,
          dots: dots,
          line: line,
          mark: widget.day,
          format: number,
          label: tr(weight ? 'Váha od {0} do {1} kg' : 'Pás od {0} do {1} cm', [
            number(line.values.first),
            number(line.values.last),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 38),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(shortDate(from, now), style: body(12)),
              Text(shortDate(to, now), style: body(12)),
            ],
          ),
        ),
      ],
    ];
  }
}
