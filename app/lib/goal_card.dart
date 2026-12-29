import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'day_bar.dart';
import 'design.dart';
import 'track_view.dart';

const _months = [
  'január', 'február', 'marec', 'apríl', 'máj', 'jún', //
  'júl', 'august', 'september', 'október', 'november', 'december',
];
String monthName(int month) => tr(_months[month - 1]);

/// Mesiac s rokom v poradí, na aké je jazyk zvyknutý.
String monthOfYear(DateTime d) => tr('{0} {1}', [monthName(d.month), d.year]);

/// 1 bod, 2 body, 5 bodov.
String points(int n) => trCount(n, '{0} bod', '{0} body', '{0} bodov');

/// Týždenný cieľ v bodoch po dňoch a kilometre za jedno zvolené obdobie, aby nesvietilo všetko naraz.
class GoalCard extends StatefulWidget {
  const GoalCard(this.tracks, {required this.day, required this.today, required this.onDay, super.key});

  final List<Track> tracks;

  /// Prezeraný deň, karta ukazuje jeho týždeň.
  final DateTime day;
  final DateTime today;
  final ValueChanged<DateTime> onDay;

  @override
  State<GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<GoalCard> {
  var _period = Period.week;

  static String _name(Period p) => switch (p) {
    Period.week => tr('Týždeň'),
    Period.month => tr('Mesiac'),
    Period.year => tr('Rok'),
  };

  /// Ktoré obdobie to je, ak nie súčasné.
  String get _past {
    final (day, today) = (widget.day, widget.today);
    if (_period == Period.week || _period.startOf(day) == _period.startOf(today)) return '';
    return _period == Period.month ? ', ${monthOfYear(day)}' : tr(', rok {0}', [day.year]);
  }

  static String _range(DateTime from) {
    final to = from.add(const Duration(days: 6));
    return '${dayMonth(from)} – ${dayMonth(to)}';
  }

  @override
  Widget build(BuildContext context) {
    final (day, today) = (widget.day, widget.today);
    final monday = Period.week.startOf(day);
    final current = monday == Period.week.startOf(today);
    final effort = totalsOf(widget.tracks, Period.week, day).effort.round();
    final left = weeklyEffortGoal - effort;
    final sum = totalsOf(widget.tracks, _period, day);
    Widget week(IconData icon, String label, int days, {bool on = true}) => IconButton(
      onPressed: on ? () => widget.onDay(day.add(Duration(days: days))) : null,
      tooltip: label,
      color: Palette.ink,
      icon: Icon(icon),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      decoration: BoxDecoration(color: Palette.mustardTint, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  current ? tr('Tento týždeň') : tr('Týždeň {0}', [_range(monday)]),
                  style: body(15, weight: 600),
                ),
              ),
              week(Icons.chevron_left_rounded, tr('Predchádzajúci týždeň'), -7),
              week(Icons.chevron_right_rounded, tr('Nasledujúci týždeň'), 7, on: !current),
              IconButton(
                onPressed: () => showGoalInfo(context),
                tooltip: tr('Ako sa rátajú body'),
                color: Palette.ink,
                icon: const Icon(Icons.info_outline),
              ),
            ],
          ),
          Text.rich(
            TextSpan(
              text: '$effort',
              style: display(34, weight: 800),
              children: [
                TextSpan(text: ' ${tr('z {0}', [points(weeklyEffortGoal)])}', style: display(16)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: min(1, effort / weeklyEffortGoal),
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: Palette.hillGreen,
            backgroundColor: Palette.surface,
            semanticsLabel: tr('Týždenný cieľ'),
          ),
          const SizedBox(height: 8),
          Text(
            left > 0
                ? current
                      ? tr('Do cieľa zostáva {0}.', [points(left)])
                      : tr('Do cieľa chýbalo {0}.', [points(left)])
                : current
                ? tr('Cieľ na tento týždeň je splnený.')
                : tr('Cieľ bol splnený.'),
            style: body(14),
          ),
          const SizedBox(height: 10),
          _days(monday),
          const SizedBox(height: 12),
          // Na úzkom telefóne a s dlhými slovami sú kilometre nad tlačidlami.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              Text(kmText(sum.footM), style: display(24, weight: 800)),
              Wrap(
                children: [
                  for (final p in Period.values)
                    Semantics(
                      selected: p == _period,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          backgroundColor: p == _period ? Palette.surface : null,
                          foregroundColor: Palette.ink,
                        ),
                        onPressed: () => setState(() => _period = p),
                        child: Text(_name(p), style: body(14, weight: p == _period ? 700 : 500)),
                      ),
                    ),
                ],
              ),
            ],
          ),
          Text(
            tr('pešo vonku{0}{1}', [
              _past,
              sum.otherM > 0 ? tr(', na kolesách a inak {0}', [kmText(sum.otherM)]) : '',
            ]),
            style: body(13),
          ),
        ],
      ),
    );
  }

  /// Body po dňoch, ťuknutím sa deň otvorí.
  Widget _days(DateTime monday) {
    final days = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];
    final done = [for (final d in days) sumOf(widget.tracks.where((t) => t.day == d)).effort];
    final most = max(weeklyEffortGoal / 5, done.reduce(max));
    return Row(
      children: [
        for (final (i, d) in days.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: d == widget.day,
              label: '${shortWeekday(i)} ${dayMonth(d)}, ${points(done[i].round())}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: d.isAfter(widget.today) ? null : () => widget.onDay(d),
                child: Column(
                  children: [
                    SizedBox(
                      height: 58,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        spacing: 2,
                        children: [
                          if (done[i] >= 0.5) Text('${done[i].round()}', style: body(12, weight: 600)),
                          Container(
                            width: 18,
                            height: 3 + 36 * done[i] / most,
                            decoration: BoxDecoration(
                              color: d.isAfter(widget.today) ? Palette.surface : Palette.hillGreen,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: d == widget.day ? Palette.ink : null,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        shortWeekday(i),
                        style: body(13, weight: 700).copyWith(color: d == widget.day ? Palette.onInk : null),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

Future<void> showGoalInfo(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Palette.surface,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(tr('Body za námahu'), style: display(24, weight: 800)),
          Text(tr('Za každú minútu pohybu podľa toho, koľko energie stojí:'), style: body(15)),
          for (final (n, what) in [
            ('2', tr('beh a strmý kopec, aj keď idete pomaly')),
            ('1', tr('svižná chôdza, bicykel, kolobežka, korčule a iný pohyb')),
            ('0', tr('veľmi pomalá chôdza, chôdza z kopca a státie')),
          ])
            Row(
              spacing: 12,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Palette.mustardTint,
                  child: Text(n, style: display(18)),
                ),
                Expanded(child: Text(what, style: body(15))),
              ],
            ),
          Text(
            tr(
              'Cieľ {0} bodov vychádza z odporúčania Svetovej zdravotníckej organizácie pre dospelých: aspoň 150 minút stredne náročného pohybu týždenne. Ak začínate, pomáha aj menej.',
              [weeklyEffortGoal],
            ),
            style: body(15),
          ),
          Text(
            tr('Body sú odhad z polohy, výšky a krokov, nie z tepu. Rátajú sa len zaznamenané trasy.'),
            style: body(13),
          ),
        ],
      ),
    ),
  ),
);
