import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'goal_card.dart';
import 'pace_view.dart';
import 'sport.dart';
import 'track_art.dart';
import 'ask_number.dart';

String number(double v, [int digits = 1]) => v.toStringAsFixed(digits).replaceAll('.', I18n.decimal);

/// Celé číslo s medzerou medzi tisíckami.
String grouped(int n) => '$n'.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => '\u00A0');

String kmText(double meters) => '${number(meters / 1000, meters < 1000 ? 2 : 1)} ${tr('km')}';

String trackTitle(Track t) => switch (t.kind) {
  null => t.sport == Sport.walk ? tr('Práve teraz') : sportTitle(t.sport),
  TrackKind.indoor => tr('Pohyb doma'),
  TrackKind.unplaced => tr('Pohyb bez GPS'),
  TrackKind.ask => tr('Uložiť trasu?'),
  TrackKind.walk => t.described?.name ?? (t.mostlyRide ? tr('Jazda') : sportTitle(t.sport)),
};

String hourMinute(DateTime t) => '${t.hour}:${'${t.minute}'.padLeft(2, '0')}';

String _date(Track t) {
  final d = t.localStart;
  final now = DateTime.now();
  final today = d.year == now.year && d.month == now.month && d.day == now.day;
  return today ? tr('dnes') : shortDate(d, now);
}

String lengthText(Duration d) =>
    d.inHours == 0 ? '${d.inMinutes} ${tr('min')}' : tr('{0} h {1} min', [d.inHours, d.inMinutes % 60]);

class TrackDetail extends StatelessWidget {
  const TrackDetail(
    this.track, {
    required this.onDelete,
    required this.onDecide,
    required this.onWeight,
    this.energyKcal,
    this.heartEnergyKcal,
    this.edits = const [],
    super.key,
  });

  final Track track;

  /// Ďalšie úpravy okrem zmazania.
  final List<(IconData, String, VoidCallback)> edits;

  /// `null`, kým nie je známa váha.
  final double? energyKcal;

  /// Odhad energie podľa tepu, `null` = nie je z čoho.
  final double? heartEnergyKcal;
  final VoidCallback onDelete;
  final void Function(bool keep) onDecide;

  /// Váha zadaná ťuknutím na chýbajúcu energiu.
  final ValueChanged<double> onWeight;

  Future<void> _askWeight(BuildContext context) async {
    final kg = await askWeight(context, null);
    if (kg != null) onWeight(kg);
  }

  @override
  Widget build(BuildContext context) {
    final t = track;
    final bare = !t.hasRoute;
    final climb = t.climbing;
    final about = t.fromTerrain ? '≈ ' : '';
    final walk = t.sport == Sport.walk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          children: [
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: bare
                    ? _Amount('${t.pace.moving.inMinutes}', 'min', 56)
                    : _Amount(number(t.distanceM / 1000, t.distanceM < 1000 ? 2 : 1), 'km', 56),
              ),
            ),
            Text.rich(
              TextSpan(
                text:
                    '${hourMinute(t.localStart)} – ${hourMinute(t.localStart.add(t.duration))}\n${bare ? tr('v pohybe') : tr('{0} v pohybe', [clock(t.pace.moving)])}',
                children: [
                  TextSpan(text: '\n${tr('celkovo {0}', [clock(t.duration)])}', style: body(13)),
                ],
              ),
              textAlign: TextAlign.right,
              style: body(15, weight: 600).copyWith(height: 1.4),
            ),
            if (t.kind != null)
              edits.isEmpty
                  ? IconButton(onPressed: onDelete, tooltip: tr('Zmazať'), icon: const Icon(Icons.delete_outline))
                  : _editMenu(),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            _Tile(tr('Body'), '${t.effort.round()}', '', Palette.mustardTint, onTap: () => showGoalInfo(context)),
            if (!bare || t.described != null)
              _Tile(
                tr('Energia'),
                energyKcal == null ? null : grouped(energyKcal!.round()),
                'kcal',
                Palette.tomatoTint,
                missing: tr('zadať váhu'),
                onTap: energyKcal == null ? () => _askWeight(context) : null,
              ),
            if (bare && t.byHand == null) _Tile(tr('Kroky'), grouped(t.steps), '', Palette.skyTint),
          ],
        ),
        if (!bare)
          Row(
            spacing: 8,
            children: [
              _Tile(tr('Stúpanie'), climb == null ? null : '$about${climb.ascentM.round()}', 'm', Palette.mintTint),
              if (climb != null) _Tile(tr('Klesanie'), '$about${climb.descentM.round()}', 'm', Palette.mintTint),
              if (t.byHand != null) _Tile(tr('Priemer'), number(t.pace.movingMps! * 3.6), 'km/h', Palette.field),
              if (walk && t.byHand == null) _Tile(tr('Kroky'), grouped(t.steps), '', Palette.skyTint),
            ],
          ),
        if (t.heart case final h?) ...[
          Row(
            spacing: 8,
            children: [
              _Tile(tr('Priemerný tep'), '${h.mean.round()}', 'tepov/min', Palette.tomatoTint),
              _Tile(tr('Najvyšší tep'), '${h.top}', 'tepov/min', Palette.tomatoTint),
            ],
          ),
          if (heartEnergyKcal case final kcal?)
            Text(
              tr('Podľa tepu by to bolo asi {0} kcal. Je to hrubý odhad, do cieľa sa neráta.', [grouped(kcal.round())]),
              style: body(13),
            ),
        ],
        if ((bare ? null : t.pace.topMps) case final top?) ...[
          Row(
            spacing: 8,
            children: [
              _Tile(tr('Najrýchlejšie'), '${(top * 3.6).round()}', 'km/h', Palette.field),
              if (t.pace.movingMps case final mps?) _Tile(tr('Priemer'), number(mps * 3.6), 'km/h', Palette.field),
              if (clock(t.pace.standing).split(' ') case [final time, final unit])
                _Tile(tr('Státie'), time, unit, Palette.field),
            ],
          ),
        ],
        if (!bare && t.pace.runs.isNotEmpty) PaceLegend([t]),
        if (t.riding > Duration.zero)
          Text(
            tr(
              'Časť záznamu vyzerá ako jazda, na toľko metrov je v nej málo krokov. Do kilometrov, krokov ani energie sa neráta.',
            ),
            style: body(13),
          ),
        if (!bare && t.heights != null) _Profile(t),
        if (t.outside && t.distanceM >= 1000) _Splits(splitsOf(t)),
        if (t.byHand != null)
          Text(
            t.described != null
                ? tr('Náročnosť odhadla AI z vášho opisu, energia je hrubý odhad.')
                : bare
                ? tr('Zapísané ručne. Bez kilometrov sa energia neráta.')
                : tr('Zapísané ručne, energia je odhad.'),
            style: body(13),
          )
        else if (!bare && climb == null && energyKcal != null && t.sport != Sport.other)
          Text(tr('Bez barometra sa energia ráta ako po rovine.'), style: body(13))
        else if (!bare && t.fromTerrain)
          Text(
            tr('Stúpanie je odhad z výšok terénu (Mapzen, EU-DEM, SRTM), menej presný než barometer.'),
            style: body(13),
          ),
        if (!bare && !walk)
          Text(
            t.sport == Sport.other
                ? tr('Energia je hrubý odhad podľa času, ako pri miernom pohybe.')
                : tr('Energia je odhad z rýchlosti a stúpania pre jazdu bez motora.'),
            style: body(13),
          ),
        if (t.kind == TrackKind.ask) ...[
          Text(tr('Nevzdialili ste sa ani 50 m od začiatku.'), style: body(15)),
          Row(
            spacing: 8,
            children: [
              Expanded(child: _Choice(tr('Uložiť trasu'), Palette.mint, Palette.onAccent, () => onDecide(true))),
              Expanded(child: _Choice(tr('Len čas a kroky'), Palette.field, Palette.ink, () => onDecide(false))),
            ],
          ),
        ],
      ],
    );
  }

  Widget _editMenu() => PopupMenuButton<VoidCallback>(
    tooltip: tr('Upraviť trasu'),
    color: Palette.surface,
    icon: Icon(Icons.edit_outlined, color: Palette.ink),
    onSelected: (action) => action(),
    itemBuilder: (_) => [
      for (final (icon, label, action) in [...edits, (Icons.delete_outline, tr('Zmazať'), onDelete)])
        PopupMenuItem(
          value: action,
          child: Row(
            spacing: 14,
            children: [
              Icon(icon, color: Palette.ink),
              Flexible(child: Text(label, style: body(16, weight: 600))),
            ],
          ),
        ),
    ],
  );
}

class TrackRow extends StatelessWidget {
  const TrackRow(this.track, {required this.selected, required this.onTap, this.name, super.key});

  final Track track;

  /// Názov známej trasy.
  final String? name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = track;
    final bare = !t.hasRoute;
    return Material(
      color: switch (t.kind) {
        TrackKind.indoor || TrackKind.unplaced => Palette.skyTint,
        TrackKind.ask => Palette.mustardTint,
        _ => Palette.mintTint,
      },
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: selected ? BorderSide(color: Palette.ink, width: 2) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 70,
        selected: selected,
        onTap: onTap,
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: bare ? Palette.sky : Palette.mint,
          child: Icon(
            switch (t.kind) {
              TrackKind.indoor => Icons.home_rounded,
              TrackKind.unplaced => Icons.location_off_rounded,
              _ => t.sport == Sport.walk ? Icons.landscape_rounded : sportIcon(t.sport),
            },
            size: 20,
            color: Palette.onAccent,
          ),
        ),
        title: Text(name ?? trackTitle(t), maxLines: 2, overflow: TextOverflow.ellipsis, style: body(16, weight: 700)),
        subtitle: Text('${_date(t)} ${hourMinute(t.localStart)}', style: body(13)),
        trailing: Text(bare ? lengthText(t.moving) : kmText(t.distanceM), style: display(20)),
      ),
    );
  }
}

/// Prepínač trás dňa.
class TrackChip extends StatelessWidget {
  const TrackChip(this.label, {required this.selected, required this.onTap, this.icon, this.color, super.key});

  final String label;
  final IconData? icon;
  final bool selected;

  /// Podklad nevybranej trasy.
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      selected: selected,
      showCheckmark: false,
      avatar: icon == null ? null : Icon(icon, size: 18, color: selected ? Palette.onInk : Palette.ink),
      label: Text(label, style: body(14, weight: 700).copyWith(color: selected ? Palette.onInk : null)),
      selectedColor: Palette.ink,
      backgroundColor: color ?? Palette.mintTint,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      onSelected: (_) => onTap(),
    ),
  );
}

/// Súčet celého dňa, alebo čísla jednej jeho trasy.
class DaySummary extends StatelessWidget {
  const DaySummary(
    this.tracks, {
    required this.energy,
    required this.steps,
    required this.onWeight,
    this.title,
    this.wholeDay = true,
    super.key,
  });

  final List<Track> tracks;
  final Map<Track, double?> energy;

  /// Za čo čísla sú.
  final String? title;
  final bool wholeDay;

  /// Všetky kroky dňa, aj mimo trás, alebo len kroky trasy. `null` = nerátali sa.
  final int? steps;
  final ValueChanged<double> onWeight;

  Future<void> _askWeight(BuildContext context) async {
    final kg = await askWeight(context, null);
    if (kg != null) onWeight(kg);
  }

  @override
  Widget build(BuildContext context) {
    final sum = sumOf(tracks);
    final about = tracks.any((t) => t.fromTerrain) ? '≈ ' : '';
    final outside = sum.footM + sum.otherM > 0;
    final measured = tracks.where((t) => t.hasEnergy);
    final noWeight = measured.any((t) => energy[t] == null);
    final kcal = measured.fold(0.0, (s, t) => s + (energy[t] ?? 0));
    final stepsTile = _Tile(
      wholeDay ? tr('Kroky za deň') : tr('Kroky'),
      steps == null ? null : grouped(steps!),
      '',
      Palette.skyTint,
    );
    if (tracks.isEmpty) return Row(children: [stepsTile]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (title != null) Text(title!, style: display(20)),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: outside
                    ? _Amount(number((sum.footM + sum.otherM) / 1000, sum.footM + sum.otherM < 1000 ? 2 : 1), 'km', 56)
                    : _Amount('${sum.moving.inMinutes}', 'min', 56),
              ),
            ),
            Text(
              [
                if (outside) tr('{0} v pohybe', [clock(sum.moving)]) else tr('v pohybe'),
                if (sum.footM > 0 && sum.otherM > 0) tr('z toho pešo {0}', [kmText(sum.footM)]),
              ].join('\n'),
              textAlign: TextAlign.right,
              style: body(15, weight: 600).copyWith(height: 1.4),
            ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            _Tile(tr('Body'), '${sum.effort.round()}', '', Palette.mustardTint, onTap: () => showGoalInfo(context)),
            if (measured.isNotEmpty)
              _Tile(
                tr('Energia'),
                noWeight ? null : grouped(kcal.round()),
                'kcal',
                Palette.tomatoTint,
                missing: tr('zadať váhu'),
                onTap: noWeight ? () => _askWeight(context) : null,
              ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            if (outside)
              _Tile(
                tr('Stúpanie'),
                sum.ascentM == null ? null : '$about${sum.ascentM!.round()}',
                'm',
                Palette.mintTint,
              ),
            if (wholeDay || steps != null) stepsTile,
          ],
        ),
      ],
    );
  }
}

/// Čas každého kilometra. Čím dlhší pás, tým rýchlejšie sa išlo.
class _Splits extends StatelessWidget {
  const _Splits(this.splits);

  final List<KmSplit> splits;

  @override
  Widget build(BuildContext context) {
    double speed(KmSplit s) => s.meters / max(1, s.moving.inMilliseconds);
    final fastest = splits.map(speed).reduce(max);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(color: Palette.field, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(tr('Po kilometroch'), style: body(14, weight: 600)),
          for (final (i, s) in splits.indexed)
            Row(
              spacing: 8,
              children: [
                SizedBox(
                  width: 50,
                  child: Text(
                    s.meters > 999 ? '${i + 1}. ${tr('km')}' : kmText(s.meters),
                    maxLines: 1,
                    style: body(13),
                  ),
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: speed(s) / fastest,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                    color: Palette.mint,
                    backgroundColor: Palette.surface,
                  ),
                ),
                Text(clock(s.moving), style: body(13, weight: 700)),
                if (s.riseM?.round() case final rise?)
                  SizedBox(
                    width: 48,
                    child: Text(
                      '${rise == 0
                          ? ''
                          : rise > 0
                          ? '+'
                          : '−'}${rise.abs()} ${tr('m')}',
                      textAlign: TextAlign.right,
                      style: body(13),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.value, this.unit, this.size);

  final String value;
  final String unit;
  final double size;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: value,
      style: display(size, weight: size > 40 ? 800 : 700),
      children: [if (unit.isNotEmpty) TextSpan(text: ' ${tr(unit)}', style: display(size > 40 ? 25 : 14))],
    ),
    maxLines: 1,
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.unit, this.color, {this.missing, this.onTap});

  final String label;

  /// `null` = nedalo sa zmerať.
  final String? value;
  final String unit;
  final Color color;

  /// `null` = „nezmerané“.
  final String? missing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(13, weight: 600)),
              SizedBox(
                height: 30,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: value == null
                      ? Row(
                          spacing: 4,
                          children: [
                            Text(missing ?? tr('nezmerané'), style: body(14, weight: onTap == null ? 400 : 700)),
                            if (onTap != null) Icon(Icons.edit_outlined, size: 16, color: Palette.ink),
                          ],
                        )
                      : _Amount(value!, unit, 22),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Profile extends StatelessWidget {
  const _Profile(this.track);

  final Track track;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: Container(
      height: 118,
      color: Palette.mintTint,
      child: CustomPaint(
        painter: ProfilePainter(track),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tr('Výškový profil'), style: body(14, weight: 600)),
              if (extremeLabel(track) case final label?) Text(label, style: body(14, weight: 700)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice(this.label, this.color, this.ink, this.onPressed);

  final String label;
  final Color color;
  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      backgroundColor: color,
      foregroundColor: ink,
    ),
    onPressed: onPressed,
    child: Text(label, style: body(15, weight: 700).copyWith(color: ink)),
  );
}
