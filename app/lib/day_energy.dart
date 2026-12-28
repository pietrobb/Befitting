import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'track_view.dart';

/// Výdaj dňa po častiach, deficit, ktorý z neho vychádza, a deficit nastavený cieľom.
class DayEnergyCard extends StatelessWidget {
  const DayEnergyCard(
    this.energy, {
    required this.eaten,
    required this.planned,
    required this.bonus,
    required this.included,
    required this.open,
    required this.onProfile,
    super.key,
  });

  /// `null`, kým v profile niečo chýba.
  final DayEnergy? energy;

  /// `null` = v ten deň nie je nič zapísané, deficit by bol vymyslený.
  final int? eaten;

  /// Bežná spotreba mínus denný cieľ, `null` bez cieľa.
  final int? planned;

  /// O koľko je cieľ dňa vyšší za pohyb, `null` bez cieľa.
  final int? bonus;

  /// Pohyb, s ktorým denný cieľ už ráta.
  final int included;

  /// Deň ešte trvá.
  final bool open;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.field,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onProfile,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 5,
          children: [
            Text(tr('Energia dňa'), style: body(15, weight: 700)),
            if (energy case final e?)
              ..._rows(e)
            else
              Text(
                tr('Po vyplnení výšky, roku narodenia, pohlavia a váhy ukážem odhad dennej spotreby.'),
                style: body(14),
              ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _rows(DayEnergy e) {
    final balance = eaten == null ? null : e.spent - eaten!;
    return [
      _row(tr('V pokoji, aj celý deň v posteli'), _kcal(e.resting)),
      _row(tr('Bežné fungovanie'), '+ ${_kcal(e.everyday)}'),
      _row(tr('Zaznamenaný pohyb'), '+ ${_kcal(e.movement)}'),
      _row(tr('Výdaj za celý deň'), _kcal(e.spent), strong: true),
      if (balance != null) ...[
        _row(tr('Zjedené'), '− ${_kcal(eaten!)}'),
        const Divider(height: 7, color: Palette.divider),
        _row(balance < 0 ? tr('Vychádza prebytok') : tr('Vychádza deficit'), _kcal(balance.abs()), strong: true),
      ],
      _row(
        (planned ?? 0) < 0 ? tr('Nastavený prebytok') : tr('Nastavený deficit'),
        planned == null ? tr('zadať') : _kcal(planned!.abs()),
      ),
      if ((bonus ?? 0) > 0) _row(tr('Cieľ zvýšený za pohyb'), '+ ${_kcal(bonus!)}'),
      if (bonus != null && e.movement > 0 && included > 0)
        Text(
          tr('Bežný pohyb za {0} kcal je už v dennom cieli, zvyšuje ho len to, čo je navyše.', [grouped(included)]),
          style: body(13),
        ),
      Text(
        open
            ? tr('Je to odhad. Výdaj je za celý deň, deficit sa každým ďalším jedlom zmenší.')
            : tr('Je to odhad z výšky, veku, váhy a zaznamenaného pohybu.'),
        style: body(13),
      ),
    ];
  }

  static String _kcal(int v) => '${grouped(v)} ${tr('kcal')}';

  static Widget _row(String label, String value, {bool strong = false}) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: Text(label, style: body(14, weight: strong ? 700 : 500)),
      ),
      Text(value, style: strong ? display(17) : body(14, weight: 600)),
    ],
  );
}
