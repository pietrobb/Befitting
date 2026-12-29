import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app_data.dart';
import 'design.dart';
import 'measures_page.dart';
import 'track_view.dart';
import 'ask_number.dart';

const _feet = '''
<svg viewBox="40 170 270 162" xmlns="http://www.w3.org/2000/svg"><defs/><g fill="#FFC4DA"><path d="M92 212c26-6 46 10 46 38 0 20-9 26-9 44 0 20-8 34-26 34s-28-15-27-36c1-18-10-24-12-42-2-20 10-34 28-38z"/><circle cx="64" cy="194" r="7"/><circle cx="79" cy="186" r="8"/><circle cx="96" cy="183" r="9"/><circle cx="119" cy="187" r="13"/></g><g fill="#FFC4DA" transform="translate(350 0) scale(-1 1)"><path d="M92 212c26-6 46 10 46 38 0 20-9 26-9 44 0 20-8 34-26 34s-28-15-27-36c1-18-10-24-12-42-2-20 10-34 28-38z"/><circle cx="64" cy="194" r="7"/><circle cx="79" cy="186" r="8"/><circle cx="96" cy="183" r="9"/><circle cx="119" cy="187" r="13"/></g></svg>''';

/// Zápis váhy a pása. Pri dennej otázke ([daily]) sa dá odmietnuť na dnes aj navždy.
class WeighPage extends StatefulWidget {
  const WeighPage(this.app, {this.daily = false, super.key});

  final AppData app;
  final bool daily;

  @override
  State<WeighPage> createState() => _WeighPageState();
}

class _WeighPageState extends State<WeighPage> {
  AppData get _app => widget.app;

  double? _kg;
  double? _waist;

  /// Kĺzavý priemer za posledných 7 dní s vážením.
  double? _average;
  String? _line;

  @override
  void initState() {
    super.initState();
    _line = _app.say('weigh ${AppData.dayKeyOf(DateTime.now())}', const [('morning_weigh_in', {})]);
    _load();
  }

  Future<void> _load() async {
    final weights = await _app.db.measures(MeasureKind.weight, limit: 14);
    final waist = await _app.db.measures(MeasureKind.waist, limit: 1);
    if (!mounted) return;
    setState(() {
      _kg = weights.firstOrNull?.value;
      _waist = waist.firstOrNull?.value;
      final trend = weightTrend({for (final w in weights) dayFromKey(w.day): w.value});
      _average = trend.isEmpty ? null : trend.values.last;
    });
  }

  Future<void> _type() async {
    final kg = await askWeight(context, _kg);
    if (kg != null) setState(() => _kg = kg);
  }

  Future<void> _measureWaist() async {
    final cm = await askNumber(context, title: tr('Pás'), unit: 'cm', value: _waist, min: 40, max: 250);
    if (cm == null) return;
    await _app.db.setMeasure(MeasureKind.waist, cm, DateTime.now());
    setState(() => _waist = cm);
  }

  Future<void> _history() async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MeasuresPage(_app)));
    await _load();
  }

  Future<void> _save() async {
    await _app.db.setWeight(_kg!, DateTime.now());
    _app.changed();
    if (mounted) Navigator.pop(context);
  }

  void _skip() {
    if (widget.daily) _app.skipWeight(DateTime.now());
    Navigator.pop(context);
  }

  void _never() {
    _app.askWeight = false;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Na váhu sa už pýtať nebudem. Zapnete to v nastaveniach.'))));
    Navigator.pop(context);
  }

  void _step(double by) => setState(() => _kg = ((_kg! + by) * 10).round() / 10);

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      // Aj gesto späť znamená „dnes nie“, inak by sa otázka hneď vrátila.
      if (didPop && widget.daily && _app.askWeight) _app.skipWeight(DateTime.now());
    },
    child: Scaffold(
      backgroundColor: Palette.skyPage,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          spacing: 12,
                          children: [
                            RoundButton(Icons.close_rounded, widget.daily ? tr('Dnes nie') : tr('Zavrieť'), _skip),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: _history,
                                  icon: const Icon(Icons.history_rounded),
                                  label: Text(tr('Zapísané váhy a pás'), style: body(15, weight: 700)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FittedBox(
                          child: Text(tr('Šliapnite na to.'), style: display(60, weight: 800).copyWith(height: 1.1)),
                        ),
                        Text(_line ?? tr('Dnešná váha'), style: _line == null ? body(18, weight: 600) : voice),
                      ],
                    ),
                    Center(
                      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: _scale()),
                    ),
                    Row(
                      spacing: 12,
                      children: [
                        RoundButton(
                          Icons.remove_rounded,
                          tr('Ubrať 0,1 kg'),
                          _kg == null ? null : () => _step(-0.1),
                          size: 64,
                        ),
                        Expanded(
                          child: Text(
                            _average == null
                                ? tr('Ťuknite na displej a napíšte váhu.')
                                : tr('Týždenný priemer {0} kg.\nJeden deň nič neznamená.', [number(_average!)]),
                            textAlign: TextAlign.center,
                            style: body(15, weight: 600).copyWith(height: 1.4),
                          ),
                        ),
                        RoundButton(
                          Icons.add_rounded,
                          tr('Pridať 0,1 kg'),
                          _kg == null ? null : () => _step(0.1),
                          size: 64,
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Row(
                          spacing: 10,
                          children: [
                            OutlinedButton(
                              style: outlined.copyWith(minimumSize: const WidgetStatePropertyAll(Size(110, 60))),
                              onPressed: _measureWaist,
                              child: Text(
                                _waist == null
                                    ? tr('Pás')
                                    : tr('Pás {0} cm', [number(_waist!, _waist! % 1 == 0 ? 0 : 1)]),
                                style: body(16, weight: 700),
                              ),
                            ),
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(60),
                                  backgroundColor: Palette.tomato,
                                  foregroundColor: Palette.onAccent,
                                ),
                                onPressed: _kg == null ? _type : _save,
                                child: Text(
                                  _kg == null ? tr('Zadať váhu') : tr('Zapísať'),
                                  style: body(18, weight: 700).copyWith(color: Palette.onAccent),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (widget.daily)
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              TextButton(
                                onPressed: _skip,
                                child: Text(tr('Dnes nie'), style: body(15, weight: 700)),
                              ),
                              TextButton(
                                onPressed: _never,
                                child: Text(tr('Už sa nepýtať'), style: body(15, weight: 700)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _scale() => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(48)),
    child: Column(
      spacing: 18,
      children: [
        Semantics(
          button: true,
          label: tr('Napísať váhu'),
          child: Material(
            color: Palette.panel,
            borderRadius: BorderRadius.circular(32),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _type,
              child: SizedBox(
                height: 116,
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: FittedBox(
                    child: Text.rich(
                      TextSpan(
                        text: _kg == null ? '– –' : number(_kg!),
                        style: display(88, weight: 700).copyWith(color: Palette.mustard, height: 1),
                        children: [
                          TextSpan(
                            text: ' ${tr('kg')}',
                            style: display(26).copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        ExcludeSemantics(child: SvgPicture.string(_feet, height: 130)),
      ],
    ),
  );
}
