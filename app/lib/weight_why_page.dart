import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'settings_ui.dart';
import 'track_view.dart';

String whyTitle(WeightWhy w) => switch (w.state) {
  WeightState.standing => tr('Prečo váha stojí'),
  WeightState.falling => tr('Prečo váha klesá'),
  WeightState.rising => tr('Prečo váha rastie'),
};

/// Čo váha robí, aj s presnosťou.
String whyVerdict(WeightWhy w) {
  if (!w.enough) {
    return tr('Na vysvetlenie treba 14 dní a 10 vážení, posledné najviac týždeň staré. Za 4 týždne ich máte {0}.', [
      w.weighings,
    ]);
  }
  final kg = w.kg.abs() < 0.05 ? number(0) : '${w.kg > 0 ? '+' : '−'}${number(w.kg.abs())}';
  final change = tr('Za {0} dní sa váha zmenila o {1} kg, presnosť je ±{2} kg.', [w.days, kg, number(w.errorKg)]);
  if (w.state != WeightState.standing) return change;
  return '$change ${tr('To sa nedá odlíšiť od bežného kolísania, preto ju appka berie ako stojacu.')}';
}

String reasonTitle(WeightReason r) => switch (r) {
  IntakeReason() => tr('Príjem a výdaj'),
  FormulaReason() => tr('Vzorec čaká viac'),
  LowDaysReason() => tr('Podozrivo nízke dni'),
  OpenDaysReason() => tr('Neuzavreté dni'),
  SaltReason() => tr('Soľ'),
  AlcoholReason() => tr('Alkohol'),
  MovementReason() => tr('Pohyb'),
  WaistReason() => tr('Pás'),
};

/// Vysvetlenie, prečo sa váha hýbe alebo stojí. Čo sa z údajov povedať nedá, to aj prizná.
class WeightWhyPage extends StatelessWidget {
  const WeightWhyPage(this.why, {super.key});

  final WeightWhy why;

  static String _tens(double v) => grouped((v / 10).round() * 10);

  static String _text(WeightReason r) => switch (r) {
    IntakeReason(:final eaten, :final spent, :final goal) => [
      tr('V priemere zjete {0} kcal denne. Z váhy vychádza, že spálite {1} až {2} kcal.', [
        _tens(eaten),
        _tens(spent.low),
        _tens(spent.high),
      ]),
      if (goal != null)
        tr('Denný cieľ aj s pohybom bol v priemere {0} kcal, zjedli ste o {1} kcal viac.', [
          _tens(goal),
          _tens(eaten - goal),
        ]),
    ].join(' '),
    FormulaReason(:final formula, :final measured) => tr(
      'Podľa vzorca by ste mali spáliť asi {0} kcal denne, z denníka a váhy vychádza {1}. Buď v denníku niečo chýba, napríklad olej alebo nápoje, alebo spálite menej, než hovorí vzorec. Z týchto údajov sa to rozlíšiť nedá.',
      [_tens(formula), _tens(measured)],
    ),
    LowDaysReason(:final days, :final eatenWithout) => tr(
      'Menej než polovica bežného príjmu je v dňoch: {0}. Ak v nich niečo chýba, v skutočnosti jete viac. Bez nich je priemer {1} kcal.',
      [days.map(dayMonth).join(', '), _tens(eatenWithout)],
    ),
    OpenDaysReason(:final open, :final days) => tr(
      'Z {0} dní nie je uzavretých {1}. Čo ste v nich zjedli, vo výpočte chýba.',
      [days, open],
    ),
    SaltReason(:final recent, :final before) => tr(
      'Pred posledným vážením ste mali asi {0} g soli denne, predtým {1} g. Viac soli na pár dní zadrží vodu a váha ukáže viac, aj keď tuku nepribudlo. Koľko z nej je voda, sa určiť nedá.',
      [recent.round(), before.round()],
    ),
    AlcoholReason(:final kcalPerDay, :final gramsPerWeek) => tr(
      'Alkohol pridáva v priemere {0} kcal denne, týždenne je to {1} g čistého alkoholu.',
      [_tens(kcalPerDay), gramsPerWeek.round()],
    ),
    MovementReason(:final before, :final after) =>
      after < before
          ? tr('Zaznamenaný pohyb klesol z {0} na {1} kcal denne. Porovnáva sa prvá a druhá polovica obdobia.', [
              _tens(before),
              _tens(after),
            ])
          : tr('Zaznamenaný pohyb stúpol z {0} na {1} kcal denne. Porovnáva sa prvá a druhá polovica obdobia.', [
              _tens(before),
              _tens(after),
            ]),
    WaistReason(:final cm) => tr(
      'Pás sa za to obdobie zmenšil o {0} cm. Tuku môže ubúdať, aj keď to na váhe nevidno.',
      [number(cm)],
    ),
  };

  static String _missing(WeightUnknown u) => switch (u) {
    FewClosedDays(:final closed, :final days) => tr(
      'Uzavretých dní je {0} z {1}. Príjem s výdajom sa dá porovnať, až keď ich je aspoň 80 %.',
      [closed, days],
    ),
    SaltUnknown(:final knownShare) => tr(
      'Množstvo soli je známe len pri {0} % kalórií, preto sa nedá povedať, či váhu drží voda.',
      [(knownShare * 100).floor()],
    ),
  };

  @override
  Widget build(BuildContext context) => SettingsScaffold(whyTitle(why), [
    const SizedBox(height: 8),
    Text(whyVerdict(why), style: body(16, weight: 600)),
    for (final r in why.reasons) ...[SettingsTitle(reasonTitle(r)), Text(_text(r), style: body(15))],
    if (why.unknowns.isNotEmpty) SettingsTitle(tr('Čo sa povedať nedá')),
    for (final u in why.unknowns)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(_missing(u), style: body(15)),
      ),
  ]);
}
