import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_data.dart';
import 'design.dart';
import 'track_view.dart';
import 'weight_row.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage(this.app, {super.key});

  final AppData app;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  AppData get _app => widget.app;

  Profile? _profile;
  double? _weight;

  final _key = TextEditingController();
  bool _testing = false;
  String? _keyError;
  List<String> _models = const [];

  @override
  void initState() {
    super.initState();
    _load();
    if (_app.hasAi) _loadModels();
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await _app.db.profile();
    final w = await _app.db.weightAt(DateTime.now().millisecondsSinceEpoch);
    if (mounted) {
      setState(() {
        _profile = p;
        _weight = w;
      });
    }
  }

  Future<void> _save(Profile p) async {
    await _app.db.saveProfile(p);
    setState(() => _profile = p);
    _app.changed();
  }

  Future<void> _loadModels() async {
    try {
      final m = await _app.models();
      if (mounted) setState(() => _models = m);
    } on LlmException {
      return; // Zoznam je len ponuka, zvolený model platí aj bez neho.
    }
  }

  Future<void> _saveKey() async {
    setState(() {
      _testing = true;
      _keyError = null;
    });
    try {
      _models = await _app.saveKey(_key.text.trim());
      _key.clear();
    } on LlmException catch (e) {
      _keyError = switch (e.failure) {
        LlmFailure.unauthorized || LlmFailure.rejected => 'Poskytovateľ kľúč odmietol.',
        LlmFailure.offline => 'Kľúč sa nedá overiť bez internetu.',
        _ => 'Overenie sa nepodarilo, skúste to o chvíľu.',
      };
    }
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _setProvider(LlmProvider p) async {
    await _app.setProvider(p);
    setState(() {
      _models = const [];
      _keyError = null;
    });
    if (_app.hasAi) await _loadModels();
  }

  /// Dočasný odhad, kým nie je dosť vážení a uzavretých dní na skutočnú spotrebu.
  double? get _estimate {
    final p = _profile!;
    if (p.sex == null || p.birthYear == null || p.heightCm == null || _weight == null) return null;
    final age = DateTime.now().year - p.birthYear!;
    return restingKcal(p.sex!, weightKg: _weight!, heightCm: p.heightCm!, age: age) * p.activityFactor;
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.pink,
        scrolledUnderElevation: 0,
        title: Text('Nastavenia', style: display(24, weight: 800)),
      ),
      body: p == null
          ? null
          : ListView(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                _title('Váha'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: Palette.hillGreen,
                  title: Text('Pýtať sa každý deň na váhu', style: body(16, weight: 600)),
                  subtitle: Text('Pri prvom otvorení dňa. Vypnite, ak chcete sledovať len pohyb.', style: body(13)),
                  value: _app.askWeight,
                  onChanged: (on) => setState(() => _app.askWeight = on),
                ),
                _title('Denný cieľ'),
                ..._goal(p),
                _title('Rozpoznanie jedla cez AI'),
                ..._ai(),
              ],
            ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 6),
    child: Text(text, style: display(20)),
  );

  Widget _value(String label, String? value, VoidCallback onTap) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: body(16, weight: 600)),
    trailing: Text(value ?? 'zadať', style: value == null ? body(15) : display(18)),
    onTap: onTap,
  );

  List<Widget> _goal(Profile p) {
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

    final estimate = _estimate;
    final goal = p.goalKcal;
    final warnings = goal == null || p.sex == null || _weight == null
        ? const <GoalWarning>{}
        : goalWarnings(p.sex!, goalKcal: goal, spentKcal: estimate ?? goal, weightKg: _weight!);
    return [
      _value(
        'Kalórie za deň',
        goal == null ? null : '${grouped(goal.round())} kcal',
        () => ask('Kalórie za deň', 'kcal', goal, 500, 10000, (v) => p.copyWith(goalKcal: Value(v))),
      ),
      _value(
        'Bielkoviny za deň',
        p.goalProteinG == null ? null : '${p.goalProteinG!.round()} g',
        () => ask('Bielkoviny za deň', 'g', p.goalProteinG, 10, 500, (v) => p.copyWith(goalProteinG: Value(v))),
      ),
      _value(
        'Výška',
        p.heightCm == null ? null : '${p.heightCm!.round()} cm',
        () => ask('Výška', 'cm', p.heightCm, 100, 250, (v) => p.copyWith(heightCm: Value(v))),
      ),
      _value(
        'Rok narodenia',
        p.birthYear?.toString(),
        () => ask(
          'Rok narodenia',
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
          Text('Pohlavie na výpočet', style: body(16, weight: 600)),
          SegmentedButton<Sex>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: Sex.female, label: Text('žena')),
              ButtonSegment(value: Sex.male, label: Text('muž')),
            ],
            selected: {?p.sex},
            onSelectionChanged: (s) => _save(p.copyWith(sex: Value(s.firstOrNull))),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        estimate == null
            ? 'Po vyplnení výšky, roku narodenia, pohlavia a váhy ukážem odhad dennej spotreby.'
            : 'Odhad dennej spotreby je ${grouped((estimate / 10).round() * 10)} kcal. '
                  'Je z tabuľkového vzorca, neskôr ho nahradí výpočet z vašich údajov.',
        style: body(14),
      ),
      if (warnings.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Notice(
            warnings.contains(GoalWarning.lowIntake)
                ? 'Taký nízky príjem je bez dohľadu lekára rizikový.'
                : 'Pri tomto cieli by ste chudli rýchlejšie než 1 % hmotnosti za týždeň.',
          ),
        ),
    ];
  }

  List<Widget> _ai() {
    final provider = _app.provider;
    final usage = _app.usage;
    return [
      DropdownButtonFormField<LlmProvider>(
        initialValue: provider,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Poskytovateľ'),
        items: [for (final p in LlmProvider.values) DropdownMenuItem(value: p, child: Text(p.label))],
        onChanged: (p) => _setProvider(p!),
      ),
      const SizedBox(height: 12),
      if (_app.hasAi) ...[
        Row(
          spacing: 8,
          children: [
            const Icon(Icons.check_circle_outline, color: Palette.hillGreen),
            Expanded(child: Text('Kľúč je uložený v telefóne', style: body(15, weight: 600))),
            TextButton(
              onPressed: () async {
                await _app.forgetKey();
                if (mounted) setState(() => _models = const []);
              },
              child: const Text('Odstrániť'),
            ),
          ],
        ),
        DropdownButtonFormField<String>(
          key: ValueKey('${provider.name} ${_app.model} ${_models.length}'),
          initialValue: _app.model,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Model'),
          items: [
            for (final m in {_app.model, ..._models}) DropdownMenuItem(value: m, child: Text(m)),
          ],
          onChanged: (m) => setState(() => _app.setModel(m!)),
        ),
        const SizedBox(height: 12),
        Text('Tento mesiac: ${usage.calls} volaní, ${grouped(usage.input + usage.output)} tokenov.', style: body(14)),
      ] else ...[
        TextField(
          controller: _key,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: 'Váš kľúč API', errorText: _keyError),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () => launchUrl(Uri.parse(provider.keyUrl), mode: LaunchMode.externalApplication),
              child: const Text('Získať kľúč'),
            ),
            FilledButton(
              onPressed: _testing || _key.text.trim().isEmpty ? null : _saveKey,
              child: Text(_testing ? 'Overujem…' : 'Overiť a uložiť'),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      Text(
        'Poskytovateľovi sa posiela text a fotky jedla, čas a názvy vašich potravín. Váha, trasy ani meno nie. '
        'Z fotiek sa pred odoslaním odstráni poloha. Pri bezplatných kľúčoch môže poskytovateľ údaje použiť na '
        'zlepšovanie svojich služieb.',
        style: body(13),
      ),
    ];
  }
}
