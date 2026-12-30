import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'commentator.dart';
import 'design.dart';
import 'goal_plan_view.dart';
import 'measures_page.dart';
import 'settings_ui.dart';
import 'track_view.dart';
import 'voice.dart' show personaName;
import 'ask_number.dart';

/// Násobok pokojovej spotreby podľa bežného dňa aj s pohybom, ktorý k nemu patrí.
const _activity = [
  (1.2, 'Väčšinou sedím'),
  (1.375, 'Sedím, denne sa prejdem'),
  (1.55, 'Som veľa na nohách'),
  (1.725, 'Fyzicky pracujem'),
];

/// Údaje o používateľovi a jeho ciele.
class ProfilePage extends StatefulWidget {
  const ProfilePage(this.app, {super.key});

  final AppData app;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  AppData get _app => widget.app;

  Profile? _profile;
  double? _weight;

  UsualDay? _usual;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await _app.db.profile();
    final w = await _app.db.weightAt(DateTime.now().millisecondsSinceEpoch);
    final usual = await _app.db.usualOn(_app.today, today: _app.today);
    if (!mounted) return;
    setState(() {
      _profile = p;
      _weight = w;
      _usual = usual;
    });
  }

  Future<void> _save(Profile p) async {
    await _app.db.saveProfile(p);
    _app.changed();
    await _load();
  }

  Future<void> _weigh() async {
    final kg = await askWeight(context, _weight);
    if (kg == null) return;
    await _app.db.setWeight(kg, DateTime.now());
    _app.changed();
    await _load();
  }

  Future<void> _measures() async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MeasuresPage(_app)));
    await _load();
  }

  @override
  Widget build(BuildContext context) =>
      SettingsScaffold(tr('Moje údaje a ciele'), _profile == null ? null : _content());

  List<Widget> _content() {
    final p = _profile!;
    Future<void> ask(
      String title,
      String unit,
      double? value,
      double min,
      double max,
      Profile Function(double) set,
    ) async {
      final v = await askNumber(context, title: title, unit: unit, value: value, min: min, max: max);
      if (v != null) await _save(set(v));
    }

    final (spent, measured) = (_usual?.kcal, _usual?.measured);
    final goal = p.goalKcal;
    final still = goal == null ? null : DayGoal(goal, usual: _usual, sex: p.sex, movement: 0).kcal;
    final warnings = goal == null || p.sex == null || _weight == null
        ? const <GoalWarning>{}
        : goalWarnings(p.sex!, goalKcal: goal, spentKcal: spent ?? goal, weightKg: _weight!);
    return [
      SettingsTitle(tr('O mne')),
      SettingsValue(tr('Váha'), _weight == null ? null : '${number(_weight!)} ${tr('kg')}', _weigh),
      SettingsAction(
        Icons.history_rounded,
        tr('Zapísané váhy a pás'),
        tr('Opraviť alebo zmazať sa dá meranie za posledných 7 dní.'),
        _measures,
      ),
      SettingsValue(
        tr('Výška'),
        p.heightCm == null ? null : '${p.heightCm!.round()} ${tr('cm')}',
        () => ask(tr('Výška'), 'cm', p.heightCm, 100, 250, (v) => p.copyWith(heightCm: Value(v))),
      ),
      SettingsValue(
        tr('Rok narodenia'),
        p.birthYear?.toString(),
        () => ask(
          tr('Rok narodenia'),
          '',
          p.birthYear?.toDouble(),
          1900,
          DateTime.now().year - 10,
          (v) => p.copyWith(birthYear: Value(v.round())),
        ),
      ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(tr('Pohlavie na výpočet'), style: body(16, weight: 600)),
          SegmentedButton<Sex>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: Sex.female, label: Text(tr('žena'))),
              ButtonSegment(value: Sex.male, label: Text(tr('muž'))),
            ],
            selected: {?p.sex},
            onSelectionChanged: (s) => _save(p.copyWith(sex: Value(s.firstOrNull))),
          ),
        ],
      ),
      const SizedBox(height: 14),
      DropdownButtonFormField<double>(
        initialValue: _activity.any((a) => a.$1 == p.activityFactor) ? p.activityFactor : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr('Môj bežný deň')),
        items: [for (final (factor, label) in _activity) DropdownMenuItem(value: factor, child: Text(tr(label)))],
        onChanged: (v) => _save(p.copyWith(activityFactor: v)),
      ),
      SettingsTitle(tr('Denný cieľ')),
      SettingsValue(
        tr('Kalórie za deň'),
        goal == null ? null : '${grouped(goal.round())} ${tr('kcal')}',
        () => ask(tr('Kalórie za deň'), 'kcal', goal, 500, 10000, (v) => p.copyWith(goalKcal: Value(v))),
      ),
      if (still != null && still < goal!.round())
        Text(
          tr('Počíta s vaším bežným pohybom. Deň sa začína na {0} kcal a zaznamenaný pohyb cieľ zvyšuje.', [
            grouped(still),
          ]),
          style: body(14),
        ),
      SettingsValue(
        tr('Bielkoviny za deň'),
        p.goalProteinG == null ? null : '${p.goalProteinG!.round()} ${tr('g')}',
        () => ask(tr('Bielkoviny za deň'), 'g', p.goalProteinG, 10, 500, (v) => p.copyWith(goalProteinG: Value(v))),
      ),
      SettingsValue(
        tr('Cieľová váha'),
        p.targetWeightKg == null ? null : '${number(p.targetWeightKg!)} ${tr('kg')}',
        () => ask(tr('Cieľová váha'), 'kg', p.targetWeightKg, 30, 300, (v) => p.copyWith(targetWeightKg: Value(v))),
      ),
      const SizedBox(height: 10),
      Text(
        measured != null
            ? tr('Z vašich údajov za {0} dní denne naozaj spálite {1} až {2} kcal.', [
                measured.days,
                grouped((measured.low / 10).round() * 10),
                grouped((measured.high / 10).round() * 10),
              ])
            : spent == null
            ? tr('Po vyplnení výšky, roku narodenia, pohlavia a váhy ukážem odhad dennej spotreby.')
            : tr(
                'Odhad dennej spotreby je {0} kcal. Je z tabuľkového vzorca, neskôr ho nahradí výpočet z vašich údajov.',
                [grouped((spent / 10).round() * 10)],
              ),
        style: body(14),
      ),
      if (warnings.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Notice(
            warnings.contains(GoalWarning.lowIntake)
                ? tr('Taký nízky príjem je bez dohľadu lekára rizikový.')
                : tr('Pri tomto cieli by ste chudli rýchlejšie než 1 % hmotnosti za týždeň.'),
          ),
        ),
      GoalPlanView(
        p,
        weight: _weight,
        spent: spent,
        today: _app.today,
        onGoal: (kcal) => _save(p.copyWith(goalKcal: Value(kcal))),
      ),
      SettingsTitle(tr('Komentátor')),
      SettingsAction(
        Icons.theater_comedy_outlined,
        personaName(_app.voice.who),
        tr('Vybrať, kto komentuje váš deň a čo si smie dovoliť.'),
        () async {
          await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CommentatorPage(_app)));
          if (mounted) setState(() {});
        },
      ),
      SettingsSwitch(
        tr('Pýtať sa každý deň na váhu'),
        _app.askWeight,
        (on) => setState(() => _app.askWeight = on),
        note: tr('Pri prvom otvorení dňa. Vypnite, ak chcete sledovať len pohyb.'),
      ),
    ];
  }
}
