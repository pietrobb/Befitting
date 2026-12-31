import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'goal_card.dart';
import 'routes_page.dart';
import 'track_view.dart';

/// Všetky trasy od najnovšej, po mesiacoch.
class HistoryPage extends StatelessWidget {
  const HistoryPage(this.app, {super.key});

  final AppData app;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Palette.mintPage,
      foregroundColor: Palette.ink,
      title: Text(tr('Všetky trasy'), style: display(22, weight: 800)),
    ),
    body: SafeArea(
      top: false,
      bottom: false,
      child: ListenableBuilder(
        listenable: app.movement,
        builder: (context, _) {
          final tracks = app.movement.tracks;
          DateTime month(Track t) => Period.month.startOf(t.day);
          final rows = <Object>[];
          for (final (i, t) in tracks.indexed) {
            if (i == 0 || month(t) != month(tracks[i - 1])) rows.add(month(t));
            rows.add(t);
          }
          return ListView.builder(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + MediaQuery.paddingOf(context).bottom),
            itemCount: rows.length,
            itemBuilder: (context, i) => switch (rows[i]) {
              final Track t => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TrackRow(
                  t,
                  name: app.movement.nameOf(t)?.name,
                  selected: false,
                  onTap: () => RoutesPage.open(context, app, t.day, t),
                ),
              ),
              final DateTime m => _month(m, totalsOf(tracks, Period.month, m)),
              _ => const SizedBox.shrink(),
            },
          );
        },
      ),
    ),
  );

  Widget _month(DateTime m, Totals sum) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(monthOfYear(m), style: display(20))),
        Text('${kmText(sum.footM + sum.otherM)}, ${points(sum.effort.round())}', style: body(14, weight: 600)),
      ],
    ),
  );
}
