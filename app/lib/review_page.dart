import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'goal_plan_view.dart';
import 'settings_ui.dart';
import 'track_view.dart';

/// Prvý a posledný deň obdobia.
String periodText(PeriodReview r) => '${dayMonth(r.from)} – ${dayMonth(r.to)}';

String _signed(double v, int digits) =>
    '${v < 0 ? '−' : '+'}${digits == 0 ? grouped(v.abs().round()) : number(v.abs(), digits)}';

/// Prehľad skončeného týždňa alebo štyroch týždňov vedľa predchádzajúcich a návrh denného cieľa.
class ReviewPage extends StatefulWidget {
  const ReviewPage(this.app, {super.key});

  final AppData app;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  AppData get _app => widget.app;

  var _span = ReviewSpan.week;

  /// O koľko období dozadu.
  var _back = 0;

  ({PeriodReview now, PeriodReview before})? _data;
  GoalAdvice? _advice;
  Profile? _profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (span, back, today) = (_span, _back, _app.today);
    Future<PeriodReview> of(int back) => _app.db.review(span.startBefore(today, back: back), span.days, today: today);
    final data = (now: await of(back), before: await of(back + 1));
    final advice = await _app.db.goalAdvice(today);
    final profile = await _app.db.profile();
    if (_app.movement.status == null) await _app.movement.refresh();
    if (!mounted || span != _span || back != _back) return;
    setState(() {
      _data = data;
      _advice = advice;
      _profile = profile;
    });
  }

  void _show(ReviewSpan span, int back) {
    _span = span;
    _back = back;
    _load();
  }

  Future<void> _setGoal(double? kcal) async {
    await _app.db.saveProfile((await _app.db.profile()).copyWith(goalKcal: Value(kcal)));
    _app.changed();
    await _load();
  }

  Future<void> _accept(double kcal) async {
    final old = _profile!.goalKcal;
    final messenger = ScaffoldMessenger.of(context);
    await _setGoal(kcal);
    messenger.showSnackBar(
      SnackBar(
        content: Text(tr('Denný cieľ je {0} kcal.', [grouped(kcal.round())])),
        action: SnackBarAction(label: tr('Vrátiť'), onPressed: () => _setGoal(old)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return SettingsScaffold(
      tr('Týždenný prehľad'),
      d == null
          ? null
          : [
              Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<ReviewSpan>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: ReviewSpan.week, label: Text(tr('Týždeň'))),
                    ButtonSegment(value: ReviewSpan.month, label: Text(tr('4 týždne'))),
                  ],
                  selected: {_span},
                  onSelectionChanged: (s) => _show(s.single, 0),
                ),
              ),
              Row(
                children: [
                  Expanded(child: Text(periodText(d.now), style: display(22, weight: 800))),
                  IconButton(
                    onPressed: () => _show(_span, _back + 1),
                    tooltip: tr('Predchádzajúce obdobie'),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    onPressed: _back == 0 ? null : () => _show(_span, _back - 1),
                    tooltip: tr('Nasledujúce obdobie'),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              Text(tr('predtým {0}', [periodText(d.before)]), style: body(14)),
              const SizedBox(height: 8),
              ..._rows(d.now, d.before),
              SettingsNote(
                tr('Uzavretých dní je {0} z {1}, vážení {2}. Príjem a bielkoviny sú priemer uzavretých dní.', [
                  d.now.closedDays,
                  d.now.days,
                  d.now.weighings,
                ]),
              ),
              SettingsTitle(tr('Denný cieľ')),
              ..._goal(),
            ],
    );
  }

  List<Widget> _rows(PeriodReview now, PeriodReview before) {
    Iterable<Track> tracks(PeriodReview r) =>
        _app.movement.tracks.where((t) => !t.day.isBefore(r.from) && !t.day.isAfter(r.to));
    final (moved, movedBefore) = (sumOf(tracks(now)), sumOf(tracks(before)));
    double? steps(PeriodReview r) {
      final known = [for (var i = 0; i < r.days; i++) ?_app.movement.stepsOn(r.from.add(Duration(days: i)))];
      return known.isEmpty ? null : known.reduce((a, b) => a + b) / known.length;
    }

    final same = now.weightKg != null && before.weightKg != null && now.sameWeightAs(before);
    return [
      _row(
        tr('Priemerná váha'),
        now.weightKg,
        before.weightKg,
        'kg',
        digits: 1,
        note: same ? tr('v rámci bežného kolísania') : null,
      ),
      if (now.waistCm != null || before.waistCm != null) _row(tr('Pás'), now.waistCm, before.waistCm, 'cm', digits: 1),
      _row(tr('Príjem za deň'), now.kcal, before.kcal, 'kcal'),
      _row(tr('Bielkoviny za deň'), now.proteinG, before.proteinG, 'g'),
      if ((now.alcoholPerWeek ?? 0) >= 1 || (before.alcoholPerWeek ?? 0) >= 1)
        _row(tr('Alkohol za týždeň'), now.alcoholPerWeek, before.alcoholPerWeek, 'g'),
      _row(
        tr('Pešo vonku za týždeň'),
        moved.footM / 1000 / _span.weeks,
        movedBefore.footM / 1000 / _span.weeks,
        'km',
        digits: 1,
      ),
      _row(tr('Body za týždeň'), moved.effort / _span.weeks, movedBefore.effort / _span.weeks, ''),
      if (steps(now) != null || steps(before) != null) _row(tr('Kroky za deň'), steps(now), steps(before), ''),
    ];
  }

  Widget _row(String label, double? now, double? before, String unit, {int digits = 0, String? note}) {
    String text(double? v) => v == null
        ? tr('bez údajov')
        : [digits == 0 ? grouped(v.round()) : number(v, digits), if (unit.isNotEmpty) tr(unit)].join(' ');
    // Rozdiel zaokrúhlených čísel, aby sedel s tým, čo je na obrazovke.
    double shown(double v) => double.parse(v.toStringAsFixed(digits));
    final change = now == null || before == null ? null : shown(shown(now) - shown(before));
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(color: Palette.field, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: body(14, weight: 600)),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(text(now), style: now == null ? body(16) : display(22)),
              if (change != null)
                Text(change == 0 ? tr('bez zmeny') : _signed(change, digits), style: body(15, weight: 700)),
            ],
          ),
          Text(
            [
              tr('predtým {0}', [text(before)]),
              ?note,
            ].join(', '),
            style: body(13),
          ),
        ],
      ),
    );
  }

  List<Widget> _goal() {
    final (a, goal) = (_advice, _profile!.goalKcal);
    if (a == null) {
      return [
        Text(
          _profile!.targetWeightKg == null
              ? tr('Zadajte cieľovú váhu a ukážem, kedy ju dosiahnete.')
              : tr('Návrh cieľa bude, keď sa vaša spotreba zmeria. Treba 28 dní zapisovania.'),
          style: body(15),
        ),
      ];
    }
    int tens(double v) => (v / 10).round() * 10;
    final (kcal, pace) = (a.goalKcal, a.pace);
    return [
      Text(
        [
          tr('Z vašich údajov za {0} dní denne naozaj spálite {1} až {2} kcal.', [
            a.measured.days,
            grouped(tens(a.measured.low)),
            grouped(tens(a.measured.high)),
          ]),
          if (goal != null)
            tr('Pri cieli {0} kcal denne vychádza asi {1} kg za týždeň.', [
              grouped(goal.round()),
              _signed(a.kgPerWeek!, 1),
            ]),
          if (a.fit == GoalFit.good) tr('To je rozumné tempo, cieľ netreba meniť.'),
          if (a.fit == GoalFit.slow) tr('To je pomalšie, než zodpovedá miernemu chudnutiu.'),
          if (a.fit == GoalFit.fast) tr('To je rýchlejšie, než odporúčam.'),
          if (a.fit == GoalFit.slow && kcal == null)
            tr('Menej jesť už neodporúčam, aj mierne tempo by bolo pod {0} kcal denne. Radšej pridajte pohyb.', [
              grouped(lowIntakeKcal(_profile!.sex!).round()),
            ]),
        ].join(' '),
        style: body(15),
      ),
      if (kcal != null && pace != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Notice(
            tr('Na tempo „{0}“ vychádza {1} kcal denne, asi {2} kg za týždeň.', [
              GoalPlanView.paceName(pace),
              grouped(kcal.round()),
              _signed(a.newKgPerWeek!, 1),
            ]),
            action: tr('Nastaviť {0} kcal', [grouped(kcal.round())]),
            onAction: () => _accept(kcal),
          ),
        ),
      if (kcal != null) SettingsNote(tr('Cieľ sa zmení, až keď ho potvrdíte.')),
    ];
  }
}
