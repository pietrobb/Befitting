import 'dart:convert';

import 'package:befitting_core/befitting_core.dart';

import 'tracking.dart';

/// Situácia, ktorá práve naozaj platí, a hodnoty do jej hlášky.
typedef Cue = (String situation, Map<String, String> values);

/// Kto komentuje deň. [nobody] = len vecné texty.
enum Persona { komornik, hrdina, krcmar, kazatel, nobody }

String personaName(Persona p) => switch (p) {
  Persona.komornik => tr('Komorník'),
  Persona.hrdina => tr('Unavený hrdina'),
  Persona.krcmar => tr('Krčmár z pohraničia'),
  Persona.kazatel => tr('Kazateľ z hôr'),
  Persona.nobody => tr('Nikto'),
};

/// Hláška zo súboru. [personal] si uťahuje z postavy používateľa, [strong] je drsná.
class _Line {
  _Line(Map<String, Object?> l)
    : situation = l['situation'] as String,
      sk = l['sk'] as String,
      _en = l['en'] as String?,
      _clean = l['sk_clean'] as String?,
      _cleanEn = l['en_clean'] as String?,
      needsDog = l['needs_dog'] == true,
      strong = l['strong_language'] == true,
      personal = l['personal'] == true;

  final String situation;
  final String sk;
  final String? _en, _clean, _cleanEn;
  final bool needsDog, strong, personal;

  /// Znenie v jazyku appky, `null` = v tomto jazyku alebo bez drsných slov hláška nie je.
  String? text({required bool rough}) {
    final (own, english) = strong && !rough ? (_clean, _cleanEn) : (sk, _en);
    if (own == null) return null;
    if (I18n.knows(own)) return tr(own);
    return I18n.language == 'en' ? english : null;
  }
}

/// Hlášky postáv zo súborov `assets/voices` a pamäť, čo už odznelo.
class Voice {
  Voice(String butler, [Map<Persona, String> others = const {}])
    : _packs = {
        for (final MapEntry(:key, :value) in {Persona.komornik: butler, ...others}.entries)
          key: [for (final l in (jsonDecode(value) as Map)['lines'] as List) _Line(l as Map<String, Object?>)],
      };

  static const quiet = Duration(days: 14);

  final Map<Persona, List<_Line>> _packs;

  /// Slovenský text hlášky -> udalosť, pri ktorej naposledy odznela, a kedy.
  final _said = <String, (String, int)>{};

  bool hasDog = false;

  /// Drsné slová. Bez nich hláška odznie v slušnom znení.
  bool rough = false;

  /// Používateľ dovolil vtipy o svojej postave. Zaznejú, len keď platí aj [heavy].
  bool teasing = false;

  /// BMI je v pásme nadváhy.
  bool heavy = false;

  Persona chosen = Persona.komornik;

  bool _speaks(Persona p) => _packs[p]?.any((l) => l.text(rough: false) != null) ?? false;

  /// Postavy, ktoré v jazyku appky majú čo povedať.
  List<Persona> get choices => [
    for (final p in Persona.values)
      if (p == Persona.nobody || _speaks(p)) p,
  ];

  /// Kto hovorí. Komu v jazyku appky hlášky chýbajú, toho zastúpi komorník.
  Persona get who => choices.contains(chosen) ? chosen : Persona.komornik;

  bool _some(bool Function(_Line l) test) =>
      _packs.values.any((lines) => lines.any((l) => test(l) && l.text(rough: true) != null));
  bool get canBeRough => _some((l) => l.strong);
  bool get canTease => _some((l) => l.personal);

  /// Poškodená pamäť (pád pri zápise) znamená len to, že sa hláška môže zopakovať skôr.
  void restore(String memory) {
    hasDog = rough = teasing = false;
    chosen = Persona.komornik;
    _said.clear();
    try {
      final m = jsonDecode(memory) as Map;
      hasDog = m['dog'] == true;
      rough = m['rough'] == true;
      teasing = m['teasing'] == true;
      chosen = Persona.values.asNameMap()[m['who']] ?? Persona.komornik;
      for (final MapEntry(:key, :value) in (m['said'] as Map).entries) {
        _said[key as String] = (value[0] as String, value[1] as int);
      }
    } on FormatException {
      return;
    }
  }

  String get memory => jsonEncode({
    'dog': hasDog,
    'rough': rough,
    'teasing': teasing,
    'who': chosen.name,
    'said': {
      for (final MapEntry(:key, :value) in _said.entries) key: [value.$1, value.$2],
    },
  });

  /// Hláška k udalosti [event], `null` = ticho. Tá istá udalosť si svoju hlášku ponechá,
  /// inej sa hláška požičia až po [quiet]. Bez [fresh] sa nová hláška neminie.
  String? say(String event, List<Cue> cues, DateTime now, {bool fresh = true}) {
    final lines = _packs[who] ?? const <_Line>[];
    final fits = [
      for (final (situation, values) in cues)
        [
          for (final l in lines)
            if (l.situation == situation && (hasDog || !l.needsDog) && (teasing && heavy || !l.personal))
              if (l.text(rough: rough) case final text?) (key: l.sk, text: text, values: values),
        ],
    ];
    var pick = fits.expand((f) => f).where((f) => _said[f.key]?.$1 == event).firstOrNull;
    if (pick == null && fresh) {
      final since = now.subtract(quiet).millisecondsSinceEpoch;
      int last(String key) => _said[key]?.$2 ?? 0;
      for (final f in fits) {
        // Najdlhšie nepočutá: inak by sa po dvoch týždňoch vracal začiatok zoznamu a koniec by neodznel nikdy.
        for (final l in f) {
          if (last(l.key) <= since && (pick == null || last(l.key) < last(pick.key))) pick = l;
        }
        if (pick != null) break;
      }
      // Pamäť sa drží slovenského textu, aby prepnutie jazyka hlášky neopakovalo.
      if (pick != null) _said[pick.key] = (event, now.millisecondsSinceEpoch);
    }
    if (pick == null) return null;
    final text = pick.values.entries.fold(pick.text, (s, v) => s.replaceAll('{${v.key}}', v.value));
    return text[0].toUpperCase() + text.substring(1);
  }
}

/// Od koľkých metrov je stúpanie kopec, a nie chvenie barometra.
const _hillM = 30;

/// Od koľkých metrov je prechádzka dlhá.
const _longM = 5000;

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
      final km = (t.distanceM / 1000).toStringAsFixed(1).replaceAll('.', I18n.decimal);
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
        if (uphill) const ('steep_climb', {}),
        if (uphill) const ('elevation_found', {}),
        // „Do kopca“ platí, len keď sa skončilo citeľne vyššie, než sa začalo.
        if (climb != null && climb.ascentM - climb.descentM >= _hillM) ('walk_saved', {'km': km}),
        if (t.distanceM >= _longM) ('long_walk', {'km': km}),
        ('walk_done', {'km': km}),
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
