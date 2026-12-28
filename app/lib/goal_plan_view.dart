import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'settings_ui.dart';
import 'track_view.dart';

/// Kedy pri dennom cieli príde cieľová váha a aké tempo si vybrať.
class GoalPlanView extends StatelessWidget {
  const GoalPlanView(
    this.profile, {
    required this.weight,
    required this.spent,
    required this.today,
    required this.onGoal,
    super.key,
  });

  final Profile profile;
  final double? weight;

  /// Denná spotreba, zmeraná alebo aspoň odhadnutá.
  final double? spent;
  final DateTime today;
  final ValueChanged<double> onGoal;

  static const _paces = {
    LossPace.gentle: ('Mierne', 'Zmenu na tanieri si takmer nevšimnete.'),
    LossPace.steady: ('Primerane', 'Odporúčam. Vidno výsledky a dá sa pri tom normálne žiť.'),
    LossPace.brisk: ('Rýchlejšie', 'Viac hladu. Skôr na pár týždňov než na celú cestu.'),
  };

  @override
  Widget build(BuildContext context) {
    final (weight, spent, target) = (this.weight, this.spent, profile.targetWeightKg);
    if (weight == null || spent == null || profile.sex == null || profile.heightCm == null) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsTitle('Kedy tam budem'),
        if (target == null)
          Text('Zadajte cieľovú váhu a ukážem, kedy ju dosiahnete.', style: body(15))
        else if (target < weight && target < underweightKg(profile.heightCm!))
          Notice(
            'Pri vašej výške je ${number(target)} kg už podváha. '
            'Zdravá váha sa začína asi na ${number(underweightKg(profile.heightCm!))} kg.',
          )
        else
          ..._plan(weight, spent, target),
      ],
    );
  }

  List<Widget> _plan(double weight, double spent, double target) {
    if ((weight - target).abs() < 0.05) return [Text('Cieľovú váhu už máte.', style: body(15))];
    GoalPlan plan(double goal) => GoalPlan(
      weightKg: weight,
      targetKg: target,
      spentKcal: spent,
      goalKcal: goal,
      activityFactor: profile.activityFactor,
    );
    final goal = profile.goalKcal;
    final paces = {
      if (target < weight)
        for (final p in LossPace.values) p: ?goalForPace(p, profile.sex!, spentKcal: spent, weightKg: weight),
    };
    return [
      if (goal != null) Text(_summary(plan(goal), weight, target), style: body(16, weight: 600)),
      if (paces.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Vyberte si tempo, denný cieľ sa podľa neho nastaví:', style: body(14)),
        for (final MapEntry(:key, :value) in paces.entries) _option(key, plan(value), selected: value == goal),
      ] else if (target < weight)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            'Menej jesť už neodporúčam, aj mierne tempo by bolo pod ${grouped(lowIntakeKcal(profile.sex!).round())} '
            'kcal denne. Radšej pridajte pohyb.',
            style: body(14),
          ),
        ),
      if (target < weight)
        SettingsNote(
          'Svaly pomáhajú udržať bielkoviny, pre vás asi ${_fives(1.2 * target)} až ${_fives(1.6 * target)} g denne, '
          'a posilňovanie. Pri chorobe obličiek sa o bielkovinách poraďte s lekárom. '
          'Ak je tempo po dvoch týždňoch ťažké, zvoľte miernejšie. Vydržať je dôležitejšie než sa ponáhľať.',
        ),
      const SettingsNote(
        'Dátum je odhad a prvé týždne sa váha hýbe aj vodou. '
        'Presnejší bude po štyroch týždňoch váženia a uzavretých dní.',
      ),
    ];
  }

  static int _fives(double g) => (g / 5).round() * 5;

  String _summary(GoalPlan p, double weight, double target) {
    final eat = 'Pri ${grouped(p.goalKcal.round())} kcal denne';
    final (days, losing) = (p.days, target < weight);
    if (days != null) {
      return days > _long
          ? '$eat by cesta na ${number(target)} kg trvala viac ako 3 roky.'
          : '$eat budete mať ${number(target)} kg asi ${_month(days)}, teda o ${_duration(days)}.';
    }
    if (losing ? p.kgPerWeek >= 0 : p.kgPerWeek <= 0) {
      return '$eat sa k ${number(target)} kg nedostanete, je to ${losing ? 'viac' : 'menej'}, než spálite.';
    }
    return '$eat sa váha zastaví asi na ${number(p.plateauKg)} kg, k ${number(target)} kg to nestačí.';
  }

  static const _long = 3 * 365;

  String _month(int days) {
    const names = [
      'v januári', 'vo februári', 'v marci', 'v apríli', 'v máji', 'v júni', //
      'v júli', 'v auguste', 'v septembri', 'v októbri', 'v novembri', 'v decembri',
    ];
    final d = today.add(Duration(days: days));
    return '${names[d.month - 1]} ${d.year}';
  }

  static String _duration(int days) {
    String count(int n, String one, String few, String many) => switch (n) {
      1 => '1 $one',
      2 || 3 || 4 => '$n $few',
      _ => '$n $many',
    };
    return days < 60
        ? count((days / 7).ceil(), 'týždeň', 'týždne', 'týždňov')
        : count((days / 30.44).round(), 'mesiac', 'mesiace', 'mesiacov');
  }

  Widget _option(LossPace pace, GoalPlan p, {required bool selected}) {
    final (label, note) = _paces[pace]!;
    final days = p.days;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? Palette.mintTint : Palette.field,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: selected ? const BorderSide(color: Palette.ink, width: 2) : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onGoal(p.goalKcal),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    children: [
                      Text(label, style: display(18)),
                      Text('${grouped(p.goalKcal.round())} kcal', style: display(18)),
                    ],
                  ),
                  Text(
                    'Najprv asi ${number(-p.kgPerWeek)} kg za týždeň, '
                    '${days == null
                        ? 'zastaví sa asi na ${number(p.plateauKg)} kg'
                        : days > _long
                        ? 'cieľ o viac ako 3 roky'
                        : 'cieľ ${_month(days)}'}.',
                    style: body(14, weight: 600),
                  ),
                  Text(note, style: body(13)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
