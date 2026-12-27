import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';

Color bandColor(Band b) => switch (b) {
  Band.slow => const Color(0xFF3A86E0),
  Band.medium => Palette.hillGreen,
  Band.fast => Palette.tomato,
};

/// Peši a na kolesách sú hranice iné, zmiešaný deň dostane len všeobecné slová.
String bandLabel(Band b, Iterable<Sport> sports) {
  final onFoot = sports.every((s) => s == Sport.walk);
  final mixed = !onFoot && sports.contains(Sport.walk);
  return switch (b) {
    Band.slow => onFoot || mixed ? 'pomaly' : 'do 10 km/h',
    Band.medium when mixed => 'stredne',
    Band.medium => onFoot ? 'chôdza' : '10 až 20 km/h',
    Band.fast when mixed => 'rýchlo',
    Band.fast => onFoot ? 'beh' : 'nad 20 km/h',
  };
}

/// Minúty a sekundy, od hodiny aj hodiny.
String clock(Duration d) {
  String two(int n) => '$n'.padLeft(2, '0');
  final tail = '${d.inMinutes % 60}:${two(d.inSeconds % 60)}';
  return d.inHours == 0 ? '$tail min' : '${d.inHours}:${tail.padLeft(5, '0')} h';
}

/// Čo znamenajú farby čiary a koľko času sa tak išlo.
class PaceLegend extends StatelessWidget {
  const PaceLegend(this.tracks, {super.key});

  final List<Track> tracks;

  @override
  Widget build(BuildContext context) {
    Widget entry(Widget mark, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        mark,
        Text(text, style: body(13, weight: 600)),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final b in Band.values)
          if (tracks.fold(Duration.zero, (sum, t) => sum + t.pace.time[b]!) case final time when time > Duration.zero)
            entry(
              Container(
                width: 18,
                height: 6,
                decoration: BoxDecoration(color: bandColor(b), borderRadius: BorderRadius.circular(3)),
              ),
              '${bandLabel(b, tracks.map((t) => t.sport))} ${clock(time)}',
            ),
        if (tracks.any((t) => t.pace.stops.isNotEmpty))
          entry(
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Palette.mustard,
                shape: BoxShape.circle,
                border: Border.all(color: Palette.ink, width: 2),
              ),
            ),
            'zastávka',
          ),
      ],
    );
  }
}
