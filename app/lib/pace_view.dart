import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';

Color bandColor(Band b) => switch (b) {
  Band.slow => const Color(0xFF3A86E0),
  Band.medium => Palette.hillGreen,
  Band.fast => Palette.tomato,
  Band.driven => const Color(0xFF8C8794),
};

/// Peši a na kolesách sú hranice iné, zmiešaný deň dostane len všeobecné slová.
String bandLabel(Band b, Iterable<Sport> sports) {
  final onFoot = sports.every((s) => s == Sport.walk);
  final mixed = !onFoot && sports.contains(Sport.walk);
  return switch (b) {
    Band.slow => onFoot || mixed ? tr('pomaly') : tr('do 10 km/h'),
    Band.medium when mixed => tr('stredne'),
    Band.medium => onFoot ? tr('chôdza') : tr('10 až 20 km/h'),
    Band.fast when mixed => tr('rýchlo'),
    Band.fast => onFoot ? tr('beh') : tr('nad 20 km/h'),
    Band.driven => tr('jazda'),
  };
}

/// Minúty a sekundy, od hodiny aj hodiny.
String clock(Duration d) {
  String two(int n) => '$n'.padLeft(2, '0');
  final tail = '${d.inMinutes % 60}:${two(d.inSeconds % 60)}';
  return d.inHours == 0 ? '$tail ${tr('min')}' : '${d.inHours}:${tail.padLeft(5, '0')} ${tr('h')}';
}

String _stops(int n) => trCount(n, '{0} zastávka', '{0} zastávky', '{0} zastávok');

/// Čo znamenajú farby čiary a koľko času sa tak išlo. Súčet časov bez jazdy je čas v pohybe.
class PaceLegend extends StatelessWidget {
  const PaceLegend(this.tracks, {super.key});

  final List<Track> tracks;

  @override
  Widget build(BuildContext context) {
    final stops = tracks.fold(0, (n, t) => n + t.pace.stops.length);
    final unmeasured = tracks.fold(Duration.zero, (sum, t) => sum + t.pace.unmeasured);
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
        if (stops > 0)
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
            _stops(stops),
          ),
        if (unmeasured > Duration.zero) Text(tr('bez GPS {0}', [clock(unmeasured)]), style: body(13, weight: 600)),
      ],
    );
  }
}
