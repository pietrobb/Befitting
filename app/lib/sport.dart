import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';

String sportTitle(Sport s) => switch (s) {
  Sport.walk => tr('Prechádzka'),
  Sport.bike => tr('Bicykel'),
  Sport.scooter => tr('Kolobežka'),
  Sport.skates => tr('Korčule'),
  Sport.other => tr('Iný pohyb'),
};

IconData sportIcon(Sport s) => switch (s) {
  Sport.walk => Icons.directions_walk,
  Sport.bike => Icons.directions_bike,
  Sport.scooter => Icons.electric_scooter,
  Sport.skates => Icons.roller_skating,
  Sport.other => Icons.more_horiz,
};

/// Opýta sa, čím sa ide von, `null` = nikam.
Future<Sport?> askSport(BuildContext context) => showModalBottomSheet<Sport>(
  context: context,
  backgroundColor: Palette.surface,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(tr('Ako idete?'), style: display(24, weight: 800)),
          for (final s in Sport.values)
            Material(
              color: s == Sport.walk ? Palette.mint : Palette.mintTint,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                minTileHeight: 58,
                leading: Icon(sportIcon(s), color: s == Sport.walk ? Palette.onAccent : Palette.ink),
                title: Text(switch (s) {
                  Sport.walk => tr('Pešo'),
                  Sport.bike => tr('Na bicykli'),
                  Sport.scooter => tr('Na kolobežke'),
                  Sport.skates => tr('Na korčuliach'),
                  Sport.other => tr('Inak na vlastný pohon'),
                }, style: body(17, weight: 700).copyWith(color: s == Sport.walk ? Palette.onAccent : null)),
                onTap: () => Navigator.pop(context, s),
              ),
            ),
        ],
      ),
    ),
  ),
);
