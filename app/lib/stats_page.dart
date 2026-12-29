import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';
import 'app_menu.dart';
import 'charts.dart';
import 'day_bar.dart';
import 'design.dart';
import 'meal_page.dart';
import 'review_page.dart';
import 'track_view.dart';
import 'weight_why_page.dart';

/// Obdobie končí prezeraným dneškom a má celé týždne, aby sa víkendy rátali rovnako.
enum StatsPeriod {
  week('Týždeň', 7),
  month('Mesiac', 28),
  year('Rok', 364);

  const StatsPeriod(this.label, this.days);

  final String label;
  final int days;
}

typedef _Data = ({
  StatsPeriod period,
  DateTime from,
  DateTime to,
  Map<DateTime, DayIntake> intake,
  Map<DateTime, double> weights,
  Map<DateTime, double> trend,
  Map<DateTime, double> waist,
  List<({String name, double kcal})> sources,
  Expenditure? spent,
  double? estimate,
  int recentClosed,
  int recentWeighed,
  WeightWhy why,
  PeriodReview week,
  double? newGoal,
});

class StatsPage extends StatefulWidget {
  const StatsPage(this.app, {super.key});

  final AppData app;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  AppData get _app => widget.app;

  var _period = StatsPeriod.month;
  _Data? _data;

  @override
  void initState() {
    super.initState();
    _app.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _app.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final (db, period, to) = (_app.db, _period, _app.today);
    final from = to.subtract(Duration(days: period.days - 1));
    // Priemer prvého dňa potrebuje aj týždeň pred ním.
    final weights = await db.measuresByDay(MeasureKind.weight, from.subtract(const Duration(days: 6)), to);
    final recent = to.subtract(const Duration(days: 28));
    final lately = await db.intakeByDay(recent, to);
    final weighed = await db.measuresByDay(MeasureKind.weight, recent, to);
    bool inside(DateTime d) => !d.isBefore(from);
    final data = (
      period: period,
      from: from,
      to: to,
      intake: await db.intakeByDay(from, to),
      weights: {
        for (final e in weights.entries)
          if (inside(e.key)) e.key: e.value,
      },
      trend: {
        for (final e in weightTrend(weights).entries)
          if (inside(e.key)) e.key: e.value,
      },
      waist: await db.measuresByDay(MeasureKind.waist, from, to),
      sources: await db.sources(from, to),
      spent: await db.expenditureOn(to),
      estimate: (await db.usualOn(to, today: to))?.kcal,
      recentClosed: lately.values.where((d) => d.closed).length,
      recentWeighed: weighed.length,
      why: await db.weightWhy(to),
      week: await db.review(ReviewSpan.week.startBefore(to), 7, today: to),
      newGoal: (await db.goalAdvice(to))?.goalKcal,
    );
    if (_app.movement.status == null) await _app.movement.refresh();
    if (mounted && period == _period) setState(() => _data = data);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Palette.overlay,
      child: ColoredBox(
        color: Palette.mustardPage,
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              Row(
                children: [
                  Expanded(child: Text(tr('Štatistiky'), style: display(26, weight: 800))),
                  if (d != null) Text(tr('od {0}', [shortDate(d.from, DateTime.now())]), style: body(14, weight: 600)),
                  AppMenu(_app),
                ],
              ),
              const SizedBox(height: 8),
              _periods(),
              if (d != null) ..._cards(d).expand((c) => [const SizedBox(height: 12), c]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _periods() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: Palette.mustardSoft, borderRadius: BorderRadius.circular(26)),
    child: Row(
      spacing: 4,
      children: [
        for (final p in StatsPeriod.values)
          Expanded(
            child: Semantics(
              selected: p == _period,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor: p == _period ? Palette.ink : null,
                ),
                onPressed: () {
                  setState(() => _period = p);
                  _load();
                },
                child: Text(
                  tr(p.label),
                  style: body(15, weight: 700).copyWith(color: p == _period ? Palette.onInk : null),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  List<Widget> _cards(_Data d) => [
    _weight(d),
    if (d.why.weighings > 0) _why(d.why),
    _review(d),
    IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Expanded(flex: 4, child: _eaten(d)),
          Expanded(flex: 5, child: _spent(d)),
        ],
      ),
    ),
    if (d.sources.isNotEmpty) _suspects(d),
    if (d.intake.values.any((i) => i.kcal > 0)) ...[_intake(d), ?_nutrients(d), _parts(d)],
    if (d.intake.values.any((i) => i.alcoholG >= 1)) _alcohol(d),
    if (d.waist.isNotEmpty) _waist(d),
    ?_sleep(d),
    ?_heart(d),
    _movement(d),
  ];

  static Widget _card(Color color, List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );

  static Widget _big(String value, String unit, {double size = 38}) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text.rich(
      TextSpan(
        text: value,
        style: display(size, weight: 800),
        children: [TextSpan(text: ' ${tr(unit)}', style: display(18))],
      ),
    ),
  );

  static String _signed(double v, String unit) => '${v > 0 ? '+' : '−'}${number(v.abs())} ${tr(unit)}';

  Widget _weight(_Data d) {
    if (d.weights.isEmpty) {
      return _card(Palette.surface, [
        Text(tr('Váha'), style: body(15, weight: 600)),
        const SizedBox(height: 4),
        Text(tr('V tomto období nie je žiadne váženie.'), style: body(15)),
      ]);
    }
    final trend = d.trend.values.toList();
    final change = trend.last - trend.first;
    return _card(Palette.surface, [
      Text(tr('Váha, 7-dňový priemer'), style: body(15, weight: 600)),
      Row(
        children: [
          Expanded(child: _big(number(trend.last), 'kg')),
          if (trend.length > 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(color: Palette.labelTint, borderRadius: BorderRadius.circular(17)),
              child: Text(change.abs() < 0.05 ? tr('bez zmeny') : _signed(change, 'kg'), style: body(15, weight: 700)),
            ),
        ],
      ),
      const SizedBox(height: 8),
      TrendChart(
        from: d.from,
        to: d.to,
        dots: d.weights,
        line: d.trend,
        format: number,
        label: tr('Váha od {0} do {1} kg', [number(trend.first), number(trend.last)]),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 16,
        children: [
          _legend(Palette.sky, 9, 9, tr('jednotlivé dni')),
          _legend(Palette.ink, 16, 4, tr('7-dňový priemer')),
        ],
      ),
    ]);
  }

  /// Vysvetlenie sa neviaže na zvolené obdobie, vždy je za posledné štyri týždne.
  Widget _why(WeightWhy w) {
    return _link(Palette.labelTint, whyTitle(w), w.enough ? () => WeightWhyPage(w) : null, [
      const SizedBox(height: 4),
      Text(whyVerdict(w), style: body(14)),
      if (w.reasons.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(w.reasons.map(reasonTitle).join(' · '), style: body(14, weight: 700)),
        ),
    ]);
  }

  Widget _review(_Data d) => _link(Palette.mintTint, tr('Týždenný prehľad'), () => ReviewPage(_app), [
    const SizedBox(height: 4),
    Text(periodText(d.week), style: body(14)),
    if (d.newGoal case final kcal?)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(tr('Návrh nového cieľa: {0} kcal', [grouped(kcal.round())]), style: body(14, weight: 700)),
      ),
  ]);

  /// Karta, ktorá otvorí podrobnosti. Bez [open] sa nedá ťuknúť.
  Widget _link(Color color, String title, Widget Function()? open, List<Widget> children) {
    final card = _card(color, [
      Row(
        children: [
          Expanded(child: Text(title, style: display(20))),
          if (open != null) Icon(Icons.chevron_right_rounded, color: Palette.ink),
        ],
      ),
      ...children,
    ]);
    if (open == null) return card;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => open())),
        child: card,
      ),
    );
  }

  static Widget _legend(Color color, double width, double height, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
      ),
      Flexible(child: Text(text, style: body(13))),
    ],
  );

  static double? _mean(Iterable<double> v) => v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;

  static List<double> _closed(_Data d) => [
    for (final i in d.intake.values)
      if (i.closed) i.kcal,
  ];

  Widget _eaten(_Data d) {
    final closed = _closed(d);
    final mean = _mean(closed);
    return _card(Palette.tomatoTint, [
      Text(tr('Priemerne zjete'), style: body(14, weight: 600)),
      if (mean != null) _big(grouped(mean.round()), '', size: 30),
      Text(
        mean == null
            ? tr('Ukáže sa po prvom uzavretom dni.')
            : trCount(
                closed.length,
                'kcal denne, {0} uzavretý deň',
                'kcal denne, {0} uzavreté dni',
                'kcal denne, {0} uzavretých dní',
              ),
        style: body(13),
      ),
    ]);
  }

  Widget _spent(_Data d) {
    final e = d.spent;
    final white = body(13).copyWith(color: Colors.white);
    int tens(double v) => (v / 10).round() * 10;
    return _card(Palette.panel, [
      Text(tr('Naozaj spálite'), style: body(14, weight: 600).copyWith(color: Colors.white)),
      if (e != null) ...[
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${grouped(tens(e.low))} – ${grouped(tens(e.high))}',
            style: display(28, weight: 800).copyWith(color: Palette.mustard),
          ),
        ),
        Text(
          tr('kcal denne, stred {0}, za {1} dní{2}', [
            grouped(tens(e.kcal)),
            e.days,
            e.usable ? '' : tr(', zatiaľ hrubý výsledok'),
          ]),
          style: white,
        ),
      ] else ...[
        Text(tr('čoskoro'), style: display(28, weight: 800).copyWith(color: Palette.mustard)),
        Text(
          tr('Treba 14 dní, z toho 80 % uzavretých, a 10 vážení. Za 4 týždne máte uzavretých dní {0} a vážení {1}.', [
            d.recentClosed,
            d.recentWeighed,
          ]),
          style: white,
        ),
        if (d.estimate case final v?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(tr('Zatiaľ odhad zo vzorca: {0} kcal.', [grouped(tens(v))]), style: white),
          ),
      ],
    ]);
  }

  Widget _suspects(_Data d) {
    final all = d.sources.fold(0.0, (s, x) => s + x.kcal);
    final top = d.sources.take(3).toList();
    final line = top.length == 3 && top.any((s) => s.name == tr('Sladké'))
        ? _app.say('stats ${_app.today.month}', const [('monthly_overview', {})])
        : null;
    final colors = [Palette.tomato, Palette.ink, Palette.proteinBlue];
    return _card(Palette.pinkPage, [
      line == null
          ? Text(tr('Najväčšie zdroje kalórií'), style: body(15, weight: 600))
          : Text(line, style: voice.copyWith(fontSize: 18)),
      const SizedBox(height: 8),
      for (final (i, s) in top.indexed)
        ShareBar(
          s.name,
          all == 0 ? 0 : s.kcal / all,
          of: all == 0 ? 1 : top.first.kcal / all,
          color: colors[i],
          back: Palette.pinkSoft,
        ),
    ]);
  }

  /// Dni pri týždni a mesiaci, týždne pri roku. Hodnotu spočíta [value] zo zadaných dní.
  static List<Bar> _bars(_Data d, {required int size, required double? Function(List<DateTime>) value}) => [
    for (var i = 0; i < d.period.days; i += size)
      if (d.from.add(Duration(days: i)) case final start)
        (
          label: size == 1 && d.period == StatsPeriod.week
              ? shortWeekday(start.weekday - 1)
              : dayMonth(start).replaceAll(' ', ''),
          value: value([for (var k = 0; k < size; k++) start.add(Duration(days: k))]),
        ),
  ];

  Widget _intake(_Data d) {
    final weekly = d.period == StatsPeriod.year;
    return _card(Palette.surface, [
      Text(weekly ? tr('Príjem, denný priemer po týždňoch') : tr('Príjem po dňoch'), style: body(15, weight: 600)),
      const SizedBox(height: 10),
      BarChart(
        _bars(
          d,
          size: weekly ? 7 : 1,
          value: (days) => _mean([
            for (final day in days)
              if (d.intake[day] case final i? when i.kcal > 0 && (!weekly || i.closed)) i.kcal,
          ]),
        ),
        color: Palette.tomato,
        unit: 'kcal',
        line: _mean(_closed(d)),
      ),
      const SizedBox(height: 6),
      if (_closed(d).isNotEmpty) _legend(Palette.ink, 16, 4, tr('priemer uzavretých dní')),
    ]);
  }

  /// Z čoho je energia uzavretých dní, `null` kým žiadny nie je.
  Widget? _nutrients(_Data d) {
    final days = [
      for (final i in d.intake.values)
        if (i.closed && i.kcal > 0) i.nutrients,
    ];
    if (days.isEmpty) return null;
    final n = days.reduce((a, b) => a + b).portion(1, of: days.length.toDouble());
    final shares = [
      (tr('Bielkoviny'), n.protein, 4 * n.protein, Palette.proteinBlue),
      (tr('Sacharidy'), n.carbs, 4 * n.carbs, Palette.mustard),
      (tr('Tuky'), n.fat, 9 * n.fat, Palette.tomato),
      if (n.fiber >= 1) (tr('Vláknina'), n.fiber, 2 * n.fiber, Palette.hillGreen),
      if (n.alcohol >= 1) (tr('Alkohol'), n.alcohol, 7 * n.alcohol, Palette.ink),
    ];
    if (n.macroKcal == 0) return null;
    final most = shares.map((s) => s.$3).reduce(max) / n.macroKcal;
    return _card(Palette.surface, [
      Text(tr('Živiny, denný priemer'), style: body(15, weight: 600)),
      Text(tr('z uzavretých dní, percentá sú podiel na energii'), style: body(13)),
      const SizedBox(height: 6),
      for (final (name, grams, kcal, color) in shares)
        ShareBar('$name\n${grams.round()} ${tr('g')}', kcal / n.macroKcal, of: most, color: color, back: Palette.field),
    ]);
  }

  Widget _parts(_Data d) {
    final sums = {for (final p in DayPart.values) p: d.intake.values.fold(0.0, (s, i) => s + (i.parts[p] ?? 0))};
    final all = sums.values.reduce((a, b) => a + b);
    final most = sums.values.reduce(max);
    return _card(Palette.surface, [
      Text(tr('Príjem podľa častí dňa'), style: body(15, weight: 600)),
      const SizedBox(height: 6),
      for (final MapEntry(:key, :value) in sums.entries)
        ShareBar(partName(key), value / all, of: most / all, color: Palette.tomato, back: Palette.field),
    ]);
  }

  Widget _alcohol(_Data d) {
    final grams = d.intake.values.fold(0.0, (s, i) => s + i.alcoholG);
    final all = d.intake.values.fold(0.0, (s, i) => s + i.kcal);
    return _card(Palette.surface, [
      Text(
        tr('Alkohol {0}', [d.period == StatsPeriod.week ? tr('po dňoch') : tr('po týždňoch')]),
        style: body(15, weight: 600),
      ),
      _big('${grams.round()}', 'g', size: 30),
      Text(
        tr('čistého alkoholu, {0} kcal, {1} % príjmu', [
          grouped((grams * 7).round()),
          all == 0 ? 0 : (grams * 700 / all).round(),
        ]),
        style: body(13),
      ),
      const SizedBox(height: 10),
      BarChart(
        _bars(
          d,
          size: d.period == StatsPeriod.week ? 1 : 7,
          value: (days) => days.fold(0.0, (s, day) => s! + (d.intake[day]?.alcoholG ?? 0)),
        ),
        color: Palette.mustard,
        unit: 'g',
      ),
    ]);
  }

  Widget _waist(_Data d) {
    final v = d.waist.values.toList();
    final change = v.last - v.first;
    return _card(Palette.surface, [
      Text(tr('Pás'), style: body(15, weight: 600)),
      Row(
        children: [
          Expanded(child: _big(number(v.last), 'cm', size: 30)),
          if (v.length > 1 && change.abs() >= 0.05) Text(_signed(change, 'cm'), style: body(15, weight: 700)),
        ],
      ),
      if (v.length > 1) ...[
        const SizedBox(height: 8),
        TrendChart(
          from: d.from,
          to: d.to,
          dots: d.waist,
          line: d.waist,
          format: number,
          label: tr('Pás od {0} do {1} cm', [number(v.first), number(v.last)]),
        ),
      ],
    ]);
  }

  /// Hodnota [of] z Health Connect po dňoch obdobia, dni bez nej chýbajú.
  Map<DateTime, double> _health(_Data d, int? Function(HealthDay) of) => {
    for (var i = 0; i < d.period.days; i++)
      if (d.from.add(Duration(days: i)) case final day)
        if (_app.movement.health[day] case final h?)
          if (of(h) case final v?) day: v.toDouble(),
  };

  Widget? _sleep(_Data d) {
    final nights = _health(d, (h) => h.sleepMin);
    final mean = _mean(nights.values);
    if (mean == null) return null;
    final weekly = d.period == StatsPeriod.year;
    return _card(Palette.surface, [
      Text(tr('Spánok, priemer za noc'), style: body(15, weight: 600)),
      _big(lengthText(Duration(minutes: mean.round())), '', size: 30),
      const SizedBox(height: 10),
      BarChart(
        _bars(
          d,
          size: weekly ? 7 : 1,
          value: (days) => switch (_mean([for (final day in days) ?nights[day]])) {
            final v? => v / 60,
            _ => null,
          },
        ),
        color: Palette.sky,
        unit: 'h',
        line: mean / 60,
      ),
    ]);
  }

  /// Pokojový tep, a keď ho hodinky nedávajú, priemer dňa.
  Widget? _heart(_Data d) {
    final resting = _health(d, (h) => h.restingBpm);
    final byDay = resting.isEmpty ? _health(d, (h) => h.meanBpm) : resting;
    final mean = _mean(byDay.values);
    if (mean == null) return null;
    final low = _health(d, (h) => h.minBpm).values;
    final high = _health(d, (h) => h.maxBpm).values;
    return _card(Palette.surface, [
      Text(resting.isEmpty ? tr('Priemerný tep') : tr('Pokojový tep'), style: body(15, weight: 600)),
      _big('${mean.round()}', 'tepov/min', size: 30),
      if (low.isNotEmpty && high.isNotEmpty)
        Text(tr('Najnižší {0}, najvyšší {1}', [low.reduce(min).round(), high.reduce(max).round()]), style: body(13)),
      if (byDay.length > 1) ...[
        const SizedBox(height: 8),
        TrendChart(
          from: d.from,
          to: d.to,
          dots: byDay,
          line: byDay,
          label: tr('Tep od {0} do {1}', [byDay.values.first.round(), byDay.values.last.round()]),
        ),
      ],
    ]);
  }

  Widget _movement(_Data d) {
    final byDay = <DateTime, List<Track>>{};
    for (final t in _app.movement.tracks) {
      if (!t.day.isBefore(d.from) && !t.day.isAfter(d.to)) (byDay[t.day] ??= []).add(t);
    }
    final sum = sumOf(byDay.values.expand((t) => t));
    final size = d.period == StatsPeriod.week ? 1 : 7;
    List<Track> of(List<DateTime> days) => [for (final day in days) ...?byDay[day]];
    return _card(Palette.surface, [
      Text(tr('Pešo vonku {0}', [size == 1 ? tr('po dňoch') : tr('po týždňoch')]), style: body(15, weight: 600)),
      _big(number(sum.footM / 1000), 'km', size: 30),
      const SizedBox(height: 10),
      BarChart(
        _bars(d, size: size, value: (days) => sumOf(of(days)).footM / 1000),
        color: Palette.mint,
        unit: 'km',
      ),
      if (sum.ascentM case final up?) ...[
        const SizedBox(height: 16),
        Text(tr('Stúpanie'), style: body(15, weight: 600)),
        _big(grouped(up.round()), 'm', size: 30),
        const SizedBox(height: 10),
        BarChart(
          _bars(d, size: size, value: (days) => sumOf(of(days)).ascentM ?? 0),
          color: Palette.hillGreen,
          unit: 'm',
        ),
      ],
    ]);
  }
}
