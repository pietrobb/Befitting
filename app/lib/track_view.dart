import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'goal_card.dart';
import 'pace_view.dart';
import 'sport.dart';
import 'track_art.dart';
import 'weight_row.dart';

String number(double v, [int digits = 1]) => v.toStringAsFixed(digits).replaceAll('.', ',');

/// Celé číslo s medzerou medzi tisíckami.
String grouped(int n) => '$n'.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => '\u00A0');

String trackTitle(Track t) => switch (t.kind) {
  null => t.sport == Sport.walk ? 'Práve teraz' : sportTitle(t.sport),
  TrackKind.indoor => 'Pohyb doma',
  TrackKind.unplaced => 'Pohyb bez GPS',
  TrackKind.ask => 'Uložiť trasu?',
  TrackKind.walk => sportTitle(t.sport),
};

String _when(Track t) {
  final d = t.localStart;
  final now = DateTime.now();
  final today = d.year == now.year && d.month == now.month && d.day == now.day;
  return '${today ? 'dnes' : '${d.day}. ${d.month}.'} ${d.hour}:${'${d.minute}'.padLeft(2, '0')}';
}

String _length(Duration d) => d.inHours == 0 ? '${d.inMinutes} min' : '${d.inHours} h ${d.inMinutes % 60} min';

class TrackDetail extends StatelessWidget {
  const TrackDetail(
    this.track, {
    required this.onDelete,
    required this.onDecide,
    required this.onWeight,
    this.energyKcal,
    super.key,
  });

  final Track track;

  /// `null`, kým nie je známa váha, a pri inom pohybe než chôdza.
  final double? energyKcal;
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
                text: '${_when(t)}\n${bare ? 'v pohybe' : '${_length(t.pace.moving)} v pohybe'}',
                children: [TextSpan(text: '\ncelkovo ${_length(t.duration)}', style: body(13))],
              ),
              textAlign: TextAlign.right,
              style: body(15, weight: 600).copyWith(height: 1.4),
            ),
            if (t.kind != null)
              IconButton(onPressed: onDelete, tooltip: 'Zmazať', icon: const Icon(Icons.delete_outline)),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            _Tile('Body', '${t.effort.round()}', '', Palette.mustardTint, onTap: () => showGoalInfo(context)),
            if (!bare)
              _Tile(
                'Energia',
                energyKcal == null ? null : grouped(energyKcal!.round()),
                'kcal',
                Palette.tomatoTint,
                missing: walk ? 'zadať váhu' : 'zatiaľ nerátam',
                onTap: walk && energyKcal == null ? () => _askWeight(context) : null,
              ),
            if (bare) _Tile('Kroky', grouped(t.steps), '', Palette.skyTint),
          ],
        ),
        if (!bare)
          Row(
            spacing: 8,
            children: [
              _Tile('Stúpanie', climb == null ? null : '${climb.ascentM.round()}', 'm', Palette.mintTint),
              if (walk) _Tile('Kroky', grouped(t.steps), '', Palette.skyTint),
            ],
          ),
        if ((bare ? null : t.pace.topMps) case final top?) ...[
          Row(
            spacing: 8,
            children: [
              _Tile('Najrýchlejšie', '${(top * 3.6).round()}', 'km/h', Palette.field),
              _Tile('Priemer', number(t.pace.movingMps! * 3.6), 'km/h', Palette.field),
              _Tile(
                'Zastávky',
                '${t.pace.stops.length}',
                t.pace.stops.isEmpty ? '' : '· ${clock(t.pace.stopped)}',
                Palette.field,
              ),
            ],
          ),
          PaceLegend([t]),
        ],
        if (!bare && climb != null) _Profile(t),
        if (!bare && climb == null && energyKcal != null)
          Text('Bez barometra sa energia ráta ako po rovine.', style: body(13)),
        if (t.kind == TrackKind.ask) ...[
          Text('Nevzdialili ste sa ani 50 m od začiatku.', style: body(15)),
          Row(
            spacing: 8,
            children: [
              Expanded(child: _Choice('Uložiť trasu', Palette.mint, () => onDecide(true))),
              Expanded(child: _Choice('Len čas a kroky', Palette.field, () => onDecide(false))),
            ],
          ),
        ],
      ],
    );
  }
}

class TrackRow extends StatelessWidget {
  const TrackRow(this.track, {required this.selected, required this.onTap, super.key});

  final Track track;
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
        side: selected ? const BorderSide(color: Palette.ink, width: 2) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 70,
        selected: selected,
        onTap: onTap,
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: bare ? const Color(0xFF8CC8FF) : Palette.mint,
          child: Icon(
            switch (t.kind) {
              TrackKind.indoor => Icons.home_rounded,
              TrackKind.unplaced => Icons.location_off_rounded,
              _ => t.sport == Sport.walk ? Icons.landscape_rounded : sportIcon(t.sport),
            },
            size: 20,
            color: Palette.ink,
          ),
        ),
        title: Text(trackTitle(t), style: body(16, weight: 700)),
        subtitle: Text(_when(t), style: body(13)),
        trailing: Text(
          bare ? _length(t.pace.moving) : '${number(t.distanceM / 1000, t.distanceM < 1000 ? 2 : 1)} km',
          style: display(20),
        ),
      ),
    );
  }
}

/// Všetky dnešné kroky, aj tie mimo trás.
class StepsToday extends StatelessWidget {
  const StepsToday(this.steps, {super.key});

  final int steps;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(color: Palette.skyTint, borderRadius: BorderRadius.circular(20)),
    child: Row(
      children: [
        Expanded(child: Text('Kroky dnes', style: body(15, weight: 600))),
        Text(grouped(steps), style: display(26, weight: 800)),
      ],
    ),
  );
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
      children: [if (unit.isNotEmpty) TextSpan(text: ' $unit', style: display(size > 40 ? 25 : 14))],
    ),
    maxLines: 1,
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.unit, this.color, {this.missing = 'nezmerané', this.onTap});

  final String label;

  /// `null` = nedalo sa zmerať.
  final String? value;
  final String unit;
  final Color color;
  final String missing;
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
                            Text(missing, style: body(14, weight: onTap == null ? 400 : 700)),
                            if (onTap != null) const Icon(Icons.edit_outlined, size: 16, color: Palette.ink),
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
              Text('Výškový profil', style: body(14, weight: 600)),
              if (extremeLabel(track) case final label?) Text(label, style: body(14, weight: 700)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice(this.label, this.color, this.onPressed);

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      backgroundColor: color,
      foregroundColor: Palette.ink,
    ),
    onPressed: onPressed,
    child: Text(label, style: body(15, weight: 700)),
  );
}
