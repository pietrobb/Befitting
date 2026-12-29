import 'dart:convert';

import 'package:befitting_core/befitting_core.dart';

import 'tracking.dart';

/// Situácia, ktorá práve naozaj platí, a hodnoty do jej hlášky.
typedef Cue = (String situation, Map<String, String> values);

typedef _Line = ({String situation, String text, bool needsDog});

/// Hlášky postavy zo súboru `assets/voices` a pamäť, čo už odznelo.
class Voice {
  Voice(String pack)
    : _lines = [
        for (final l in (jsonDecode(pack) as Map)['lines'] as List)
          (situation: l['situation'] as String, text: l['sk'] as String, needsDog: l['needs_dog'] == true),
      ];

  static const quiet = Duration(days: 14);

  final List<_Line> _lines;

  /// Text hlášky -> udalosť, pri ktorej naposledy odznela, a kedy.
  final _said = <String, (String, int)>{};

  bool hasDog = false;

  /// Poškodená pamäť (pád pri zápise) znamená len to, že sa hláška môže zopakovať skôr.
  void restore(String memory) {
    hasDog = false;
    _said.clear();
    try {
      final m = jsonDecode(memory) as Map;
      hasDog = m['dog'] == true;
      for (final MapEntry(:key, :value) in (m['said'] as Map).entries) {
        _said[key as String] = (value[0] as String, value[1] as int);
      }
    } on FormatException {
      return;
    }
  }

  String get memory => jsonEncode({
    'dog': hasDog,
    'said': {
      for (final MapEntry(:key, :value) in _said.entries) key: [value.$1, value.$2],
    },
  });

  /// Hláška k udalosti [event], `null` = ticho. Tá istá udalosť si svoju hlášku ponechá,
  /// inej sa hláška požičia až po [quiet]. Bez [fresh] sa nová hláška neminie.
  String? say(String event, List<Cue> cues, DateTime now, {bool fresh = true}) {
    final fits = [
      for (final (situation, values) in cues)
        for (final l in _lines)
          if (l.situation == situation && (hasDog || !l.needsDog)) (l.text, values),
    ];
    var pick = fits.where((f) => _said[f.$1]?.$1 == event).firstOrNull;
    if (pick == null && fresh) {
      final since = now.subtract(quiet).millisecondsSinceEpoch;
      pick = fits.where((f) => (_said[f.$1]?.$2 ?? 0) <= since).firstOrNull;
      if (pick != null) _said[pick.$1] = (event, now.millisecondsSinceEpoch);
    }
    if (pick == null) return null;
    // Pamäť sa drží slovenského textu, aby prepnutie jazyka hlášky neopakovalo.
    final text = pick.$2.entries.fold(tr(pick.$1), (s, v) => s.replaceAll('{${v.key}}', v.value));
    return text[0].toUpperCase() + text.substring(1);
  }
}

/// Od koľkých metrov je stúpanie kopec, a nie chvenie barometra.
const _hillM = 30;

/// Čo platí o zobrazenej trase [t], od najšpecifickejšej situácie.
/// Kým systém sledovanie zastavil, nič iné sa nehovorí.
List<Cue> cuesFor(TrackingStatus s, Track? t, List<Track> all, DateTime now) {
  if (s.stoppedBySystem) return const [('tracking_stopped_by_system', {})];
  // Hlášky sú zatiaľ len o chôdzi, ktorú telefón naozaj videl.
  if (t == null || t.sport != Sport.walk || t.byHand != null) return const [];
  switch (t.kind) {
    case null:
      return [if (t.manual) const ('walk_start', {})];
    case TrackKind.ask || TrackKind.unplaced:
      return const [];
    case TrackKind.indoor:
      return [
        ('indoor_movement', {'minutes': minutesInWords(t.duration.inMinutes)}),
      ];
    case TrackKind.walk:
      final climb = t.climbing;
      final uphill = climb != null && climb.ascentM >= _hillM;
      final sameDay = all.where(
        (o) =>
            o.kind == TrackKind.walk &&
            o.sport == Sport.walk &&
            o.startMs <= t.startMs &&
            _sameDay(o.localStart, t.localStart),
      );
      return [
        if (_sameDay(t.localStart, now) && sameDay.length == 2) const ('second_walk', {}),
        if (uphill && climb.descentM >= _hillM && t.closedLoop) const ('hilly_loop', {}),
        if (uphill) const ('elevation_found', {}),
        // „Do kopca“ platí, len keď sa skončilo citeľne vyššie, než sa začalo.
        if (climb != null && climb.ascentM - climb.descentM >= _hillM)
          ('walk_saved', {'km': (t.distanceM / 1000).toStringAsFixed(1).replaceAll('.', I18n.decimal)}),
      ];
  }
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// „dvanásť minút“, od sto číslicami.
String minutesInWords(int n) {
  if (I18n.language != 'sk') return trCount(n, '{0} minúta', '{0} minúty', '{0} minút');
  const small = [
    'nula', 'jedna', 'dve', 'tri', 'štyri', 'päť', 'šesť', 'sedem', 'osem', 'deväť', 'desať', //
    'jedenásť', 'dvanásť', 'trinásť', 'štrnásť', 'pätnásť', 'šestnásť', 'sedemnásť', 'osemnásť', 'devätnásť',
  ];
  const tens = [
    '',
    '',
    'dvadsať',
    'tridsať',
    'štyridsať',
    'päťdesiat',
    'šesťdesiat',
    'sedemdesiat',
    'osemdesiat',
    'deväťdesiat',
  ];
  final words = switch (n) {
    < 20 => small[n],
    < 100 =>
      tens[n ~/ 10] +
          switch (n % 10) {
            0 => '',
            1 => 'jeden',
            2 => 'dva',
            final u => small[u],
          },
    _ => '$n',
  };
  return '$words ${switch (n) {
    1 => 'minúta',
    2 || 3 || 4 => 'minúty',
    _ => 'minút',
  }}';
}
