import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'track_view.dart';

/// 1 bod, 2 body, 5 bodov.
String points(int n) => switch (n) {
  1 => '1 bod',
  2 || 3 || 4 => '$n body',
  _ => '$n bodov',
};

/// Týždenný cieľ v bodoch a kilometre za jedno zvolené obdobie, aby nesvietilo všetko naraz.
class GoalCard extends StatefulWidget {
  const GoalCard(this.tracks, {required this.today, super.key});

  final List<Track> tracks;
  final DateTime today;

  @override
  State<GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<GoalCard> {
  var _period = Period.week;

  static String _name(Period p) => switch (p) {
    Period.week => 'Týždeň',
    Period.month => 'Mesiac',
    Period.year => 'Rok',
  };

  static String _km(double m) => '${number(m / 1000, m < 1000 ? 2 : 1)} km';

  @override
  Widget build(BuildContext context) {
    final effort = totalsOf(widget.tracks, Period.week, widget.today).effort.round();
    final left = weeklyEffortGoal - effort;
    final sum = totalsOf(widget.tracks, _period, widget.today);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      decoration: BoxDecoration(color: Palette.mustardTint, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Týždenný cieľ', style: body(15, weight: 600))),
              IconButton(
                onPressed: () => showGoalInfo(context),
                tooltip: 'Ako sa rátajú body',
                color: Palette.ink,
                icon: const Icon(Icons.info_outline),
              ),
            ],
          ),
          Text.rich(
            TextSpan(
              text: '$effort',
              style: display(34, weight: 800),
              children: [TextSpan(text: ' z ${points(weeklyEffortGoal)}', style: display(16))],
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: min(1, effort / weeklyEffortGoal),
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: Palette.hillGreen,
            backgroundColor: Colors.white,
            semanticsLabel: 'Týždenný cieľ',
          ),
          const SizedBox(height: 8),
          Text(left > 0 ? 'Do cieľa zostáva ${points(left)}.' : 'Cieľ na tento týždeň je splnený.', style: body(14)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(_km(sum.footM), style: display(24, weight: 800)),
                ),
              ),
              const SizedBox(width: 10),
              for (final p in Period.values)
                Semantics(
                  selected: p == _period,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      backgroundColor: p == _period ? Colors.white : null,
                      foregroundColor: Palette.ink,
                    ),
                    onPressed: () => setState(() => _period = p),
                    child: Text(_name(p), style: body(14, weight: p == _period ? 700 : 500)),
                  ),
                ),
            ],
          ),
          Text('pešo vonku${sum.otherM > 0 ? ', na kolesách a inak ${_km(sum.otherM)}' : ''}', style: body(13)),
        ],
      ),
    );
  }
}

Future<void> showGoalInfo(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Colors.white,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text('Body za námahu', style: display(24, weight: 800)),
          Text('Za každú minútu pohybu podľa toho, koľko energie stojí:', style: body(15)),
          for (final (n, what) in const [
            ('2', 'beh a strmý kopec, aj keď idete pomaly'),
            ('1', 'svižná chôdza, bicykel, kolobežka, korčule a iný pohyb'),
            ('0', 'veľmi pomalá chôdza, chôdza z kopca a státie'),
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
            'Cieľ $weeklyEffortGoal bodov vychádza z odporúčania Svetovej zdravotníckej organizácie pre dospelých: '
            'aspoň 150 minút stredne náročného pohybu týždenne. Ak začínate, pomáha aj menej.',
            style: body(15),
          ),
          Text('Body sú odhad z polohy, výšky a krokov, nie z tepu. Rátajú sa len zaznamenané trasy.', style: body(13)),
        ],
      ),
    ),
  ),
);
